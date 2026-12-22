/// Keeps every way out of the phone in one file (docs/spec/06-architecture.md
/// §7, `GRD-011`, `GRD-015`), and the packages of paid or curious services out
/// of the app. It reads the code with Dart's own parser.
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const door = 'app/lib/platform/rate_client.dart';
const folders = ['app/lib', 'packages/engines/lib', 'packages/store/lib'];
const lock = 'pubspec.lock';
const manifests = [
  'app/android/app/src/main/AndroidManifest.xml',
  'app/ios/Runner/Info.plist',
];

/// The only host, and what it is for.
const Map<String, String> rateSources = {
  'api.frankfurter.dev': 'reference rates of the central banks',
};

/// What opens a connection, in Dart and in Flutter.
const _ways = {
  'HttpClient', 'HttpServer', 'Socket', 'SecureSocket', 'RawSocket', //
  'RawSecureSocket', 'RawDatagramSocket', 'ServerSocket', 'WebSocket',
  'InternetAddress', 'NetworkImage', 'NetworkAssetBundle',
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
  'usesCleartextTraffic="true")',
  caseSensitive: false,
);

List<String> checkCode(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final visitor = _Visitor();
  parsed.unit.accept(visitor);
  String line(int offset) =>
      '${parsed.lineInfo.getLocation(offset).lineNumber}';
  return [
    for (final (offset, what) in visitor.found)
      if (path != door || !visitor.isHttp(what))
        '$path:${line(offset)}: $what opens a connection: only $door may',
    if (path == door)
      for (final host in visitor.hosts)
        if (!rateSources.containsKey(host))
          '$path: $host is not a source of rates',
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

final class _Visitor extends RecursiveAstVisitor<void> {
  final List<(int, String)> found = [];
  final Set<String> hosts = {};

  bool isHttp(String what) => what == 'package:http';

  void _name(int offset, String name) {
    if (_ways.contains(name)) found.add((offset, name));
  }

  @override
  void visitImportDirective(ImportDirective node) {
    if (node.uri.stringValue?.startsWith('package:http/') ?? false) {
      found.add((node.offset, 'package:http'));
    }
    super.visitImportDirective(node);
  }

  @override
  void visitNamedType(NamedType node) {
    _name(node.offset, node.name.lexeme);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    _name(node.offset, node.name);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'network' && '${node.target}' == 'Image') {
      found.add((node.offset, 'Image.network'));
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    if ('$node' == 'Image.network') found.add((node.offset, 'Image.network'));
    super.visitConstructorName(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final text = node.value.replaceFirst(RegExp('^https?://'), '');
    final host = text.split('/').first;
    if (RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+$').hasMatch(host)) hosts.add(host);
    super.visitSimpleStringLiteral(node);
  }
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
    ...checkPackages(File(lock).readAsStringSync()),
    for (final path in manifests)
      ...checkManifest(path, File(path).readAsStringSync()),
  ]..forEach(stderr.writeln);
  stdout.writeln(
    'check_network: ${problems.length} problem(s) in ${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
