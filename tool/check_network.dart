/// Keeps every way out of the phone in one file (docs/spec/06-architecture.md
/// §7, `GRD-011`, `GRD-015`), and the packages of paid or curious services out
/// of the app. It reads the code with Dart's own parser.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const door = 'app/lib/platform/network.dart';

/// The files that ask something through the door. They name a request and an
/// answer of the package, and make no client.
const callers = {
  'app/lib/platform/rate_client.dart',
  'app/lib/platform/drive_client.dart',
  // These hold the client of the door for them.
  'app/lib/backup/drive_backups.dart',
};
const folders = [
  'app/lib',
  'packages/engines/lib',
  'packages/store/lib',
  'packages/drive_access/lib',
];

/// The code of ours that runs outside Dart.
const nativeFolders = [
  // Not `main` alone: what lies in `release` is built too.
  'app/android/app/src',
  'app/ios/Runner',
  'packages/drive_access/android',
];
const lock = 'pubspec.lock';
const manifests = [
  'app/android/app/src/main/AndroidManifest.xml',
  'app/ios/Runner/Info.plist',
];

/// The only hosts, and what they are for.
const Map<String, String> hosts = {
  'api.frankfurter.dev': 'reference rates of the central banks',
  'www.googleapis.com': 'the Google Drive of the user, for sealed backups',
};

/// What opens a connection: all of `dart:io`, then Flutter.
const _ways = {
  'HttpClient', 'HttpServer', 'Socket', 'SecureSocket', 'RawSocket', //
  'RawSecureSocket', 'RawDatagramSocket', 'RawSynchronousSocket',
  'ServerSocket', 'RawServerSocket', 'SecureServerSocket',
  'RawSecureServerSocket', 'WebSocket', 'InternetAddress', 'Process',
  'NetworkImage', 'NetworkAssetBundle', 'assetNetwork', 'memoryNetwork',
  'HttpOverrides', 'createHttpClient', 'SecurityContext',
};

/// The only package that may, and what it offers beside its client: each of
/// these makes a client of its own.
const _http = 'package:http/http.dart';
const _httpFunctions = {
  'get', 'post', 'put', 'patch', 'delete', 'head', 'read', 'readBytes', //
  'runWithClient',
};

/// Parts of the names of packages that upload, or that cost money.
const _unwanted = [
  'firebase', 'google_ml_kit', 'mlkit', 'sentry', 'crashlytics', 'bugsnag', //
  'datadog', 'amplitude', 'mixpanel', 'posthog', 'segment', 'appsflyer',
  'adjust_sdk', 'google_mobile_ads', 'facebook', 'openai', 'anthropic',
  'google_generative_ai', 'langchain', 'azure', 'aws_', 'amplify',
  'purchases_flutter', 'supabase',
];

/// Keys such a service asks for in the manifest of a phone.
final _keys = RegExp(
  r'(api[_.]?key|google_app_id|GADApplicationIdentifier|com\.google\.firebase|'
  r'com\.google\.android\.gms\.ads|sentry|NSAllowsArbitraryLoads|'
  'usesCleartextTraffic="true"|networkSecurityConfig)',
  caseSensitive: false,
);

List<String> checkCode(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final isCaller = callers.contains(path);
  final visitor = _Visitor(atTheDoor: path == door, isCaller: isCaller);
  parsed.unit.accept(visitor);
  String line(int offset) =>
      '${parsed.lineInfo.getLocation(offset).lineNumber}';
  return [
    for (final (offset, what) in visitor.found)
      '$path:${line(offset)}: $what opens a connection: only $door may, once',
    if (path == door || isCaller)
      for (final host in visitor.hosts)
        if (!hosts.containsKey(host)) '$path: $host is not a known host',
  ];
}

List<String> checkPackages(String lock) => [
  for (final match in RegExp(
    r'^  ([a-z0-9_]+):$',
    multiLine: true,
  ).allMatches(lock))
    for (final part in _unwanted)
      if (match[1]!.contains(part))
        '${match[1]} sends data to a service, or costs money',
];

List<String> checkManifest(String path, String text) => [
  for (final match in _keys.allMatches(text))
    '$path: ${match[0]} belongs to a service this app does not use',
];

/// What opens a connection in Kotlin, Java or Swift.
final _nativeWays = RegExp(
  r'\b(?:java\.net|javax\.net|okhttp3?|HttpURLConnection|URLConnection|'
  r'SSLSocket\w*|DatagramSocket|DownloadManager|WebView|CronetEngine|'
  r'HttpEngine|UrlRequest\w*|MediaPlayer|ExoPlayer|openStream|'
  'ConnectivityManager|(?:NS)?URLSession|NSURLConnection|NWConnection|'
  'WKWebView|'
  r'CFSocket\w*|CFStream\w*|CFReadStream\w*|\w*[cC]ontentsOfURL|URLWithString|'
  // An address made of a text. The one of a file has a name of its own.
  r'(?:NS)?URL(?:\.init)?(?=\s*\(\s*string:))\b',
);

List<String> checkNative(String path, String text) => [
  for (final match in _nativeWays.allMatches(text))
    '$path: ${match[0]} opens a connection: only $door may',
];

final class _Visitor extends RecursiveAstVisitor<void> {
  new({required this.atTheDoor, required this.isCaller});

  final bool atTheDoor;
  final bool isCaller;

  /// Whether the names of the package mean something here.
  bool get _isNear => atTheDoor || isCaller;
  final List<(int, String)> found = [];
  final Set<String> hosts = {};

  void _name(int offset, String name) {
    if (_ways.contains(name)) found.add((offset, name));
  }

  void _directive(NamespaceDirective node, {required bool isAllowed}) {
    for (final uri in [
      node.uri.stringValue,
      for (final other in node.configurations) other.uri.stringValue,
    ]) {
      if ((uri?.startsWith('package:http/') ?? false) &&
          !(isAllowed && uri == _http)) {
        found.add((node.offset, '$uri'));
      }
    }
  }

  /// A part has no imports of its own, and is read as another file.
  @override
  void visitPartDirective(PartDirective node) {
    if (_isNear) found.add((node.offset, 'a part of this file'));
  }

  // Without a prefix, so that the names below are recognised.
  @override
  void visitImportDirective(ImportDirective node) =>
      _directive(node, isAllowed: _isNear && node.prefix == null);

  @override
  void visitExportDirective(ExportDirective node) =>
      _directive(node, isAllowed: false);

  @override
  void visitNamedType(NamedType node) {
    _name(node.offset, node.name.lexeme);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _name(node.offset, node.name);
    final owner = switch (node.parent) {
      MethodInvocation(:final target, :final methodName)
          when methodName == node =>
        target,
      PrefixedIdentifier(:final prefix, :final identifier)
          when identifier == node =>
        prefix,
      PropertyAccess(:final target, :final propertyName)
          when propertyName == node =>
        target,
      _ => null,
    };
    if (node.name == 'network' &&
        ('$owner'.endsWith('Image') || node.parent is DotShorthandInvocation)) {
      found.add((node.offset, 'Image.network'));
    }
    if (_isNear && owner == null) {
      if (node.name == 'Client') _client(node);
      if (_httpFunctions.contains(node.name)) {
        found.add((node.offset, '${node.name}()'));
      }
    }
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    if ('$node'.endsWith('Image.network')) {
      found.add((node.offset, 'Image.network'));
    }
    if (_isNear && node.type.name.lexeme == 'Client') _client(node);
    super.visitConstructorName(node);
  }

  void _client(AstNode node) {
    final variables = node
        .thisOrAncestorOfType<TopLevelVariableDeclaration>()
        ?.variables
        .variables;
    if (!atTheDoor || variables?.first.name.lexeme != 'networkProvider') {
      found.add((node.offset, 'a second Client'));
    }
  }

  /// A request that is sent without a client makes one.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (_isNear &&
        node.methodName.name == 'send' &&
        node.argumentList.arguments.isEmpty) {
      found.add((node.methodName.offset, 'send()'));
    }
    super.visitMethodInvocation(node);
  }

  void _host(String text) {
    final isAddress = text.contains('//');
    final host = Uri.tryParse(isAddress ? text : '//$text')?.host ?? '';
    if (isAddress && host.isNotEmpty ||
        RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+$').hasMatch(host)) {
      hosts.add(host);
    }
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) => _host(node.value);

  @override
  void visitInterpolationString(InterpolationString node) => _host(node.value);
}

void main() {
  final files = [
    for (final folder in folders)
      ...Directory(folder)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart')),
  ];
  final problems = [
    for (final file in files) ...checkCode(file.path, file.readAsStringSync()),
    for (final folder in nativeFolders)
      for (final file in Directory(folder).listSync(recursive: true))
        if (file is File &&
            RegExp(r'\.(kt|java|swift|m|h)$').hasMatch(file.path))
          ...checkNative(file.path, file.readAsStringSync()),
    ...checkPackages(File(lock).readAsStringSync()),
    for (final path in manifests)
      ...checkManifest(path, File(path).readAsStringSync()),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_network: ${problems.length} problem(s) in ${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
