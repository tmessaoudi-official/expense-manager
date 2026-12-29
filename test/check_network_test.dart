import 'package:test/test.dart';

import '../tool/check_network.dart';

void main() {
  test('guard_no_network: one file opens a connection', () {
    for (final code in [
      "import 'package:http/http.dart';",
      "import 'package:http/io_client.dart' as web;",
      'final client = HttpClient();',
      'final client = io.HttpClient();',
      "final page = Socket.connect('a.b', 443);",
      "final socket = WebSocket.connect('wss://a.b');",
      "final picture = Image.network('https://a.b/c.png');",
      "final picture = NetworkImage('https://a.b/c.png');",
      'HttpClient? client;',
      "final s = RawSynchronousSocket.connectSync('a.b', 443);",
      "final s = SecureServerSocket.bind('a.b', 443, context);",
      "export 'package:http/http.dart';",
      "import 'a.dart' if (dart.library.io) 'package:http/http.dart';",
      "final p = FadeInImage.assetNetwork(placeholder: a, image: 'b');",
      "final p = FadeInImage.memoryNetwork(placeholder: a, image: 'b');",
      "final p = const FadeInImage.assetNetwork(placeholder: a, image: 'b');",
      "final p = m.Image.network('https://a.b/c.png');",
      "final p = const Image.network('https://a.b/c.png');",
      "final p = const m.Image.network('https://a.b/c.png');",
      'final pictures = addresses.map(Image.network);',
      'final pictures = addresses.map(m.Image.network);',
      "Image p = .network('https://a.b/c.png');",
    ]) {
      expect(checkCode('app/lib/ui/a.dart', code), hasLength(1), reason: code);
    }
    for (final name in [
      'HttpServer', 'SecureSocket', 'RawSocket', 'RawSecureSocket', //
      'RawDatagramSocket', 'ServerSocket', 'RawServerSocket',
      'RawSecureServerSocket', 'InternetAddress', 'Process',
      'NetworkAssetBundle',
    ]) {
      expect(
        checkCode('app/lib/ui/a.dart', 'final x = $name.start(a);'),
        hasLength(1),
        reason: name,
      );
    }
    expect(checkCode('app/lib/ui/a.dart', 'final x = a.network;'), isEmpty);
    expect(checkCode('app/lib/ui/a.dart', "import 'dart:io';"), isEmpty);
    // Not even there without the package that is meant for it.
    expect(checkCode(door, 'final client = HttpClient();'), hasLength(1));
    expect(checkCode(door, "import 'package:http/http.dart';"), isEmpty);
  });

  test('guard_no_network: the one file has one client, behind its door', () {
    const provider =
        'final networkProvider = Provider((ref) { '
        'final client = Client(); return Door(client); });';
    expect(checkCode(door, provider), isEmpty);
    expect(checkCode(door, 'final Client _client;'), isEmpty);
    expect(checkCode(door, 'f() => _client.send(request);'), isEmpty);
    expect(checkCode(door, "f() => ref.read('a');"), isEmpty);
    for (final code in [
      'final other = Client();',
      'final other = new Client();',
      'final other = Client.new;',
      'f() => get(address);',
      'f() => post(address, body: amount);',
      "f() => Request('GET', address).send();",
      "export 'package:http/http.dart';",
      "import 'package:http/io_client.dart';",
      "import 'package:http/http.dart' as web;",
    ]) {
      expect(checkCode(door, code), hasLength(1), reason: code);
    }
  });

  test('guard_no_network: who asks through the door makes no client', () {
    for (final path in callers) {
      for (final code in [
        "import 'package:http/http.dart';",
        'f(BaseClient network) => network.send(request);',
        "final asked = AbortableRequest('GET', address);",
        "const host = 'www.googleapis.com';",
        "const type = 'application/vnd.google-apps.folder';",
      ]) {
        expect(checkCode(path, code), isEmpty, reason: code);
      }
      for (final code in [
        'final other = Client();',
        'final networkProvider = Provider((ref) => Client());',
        'f() => get(address);',
        "f() => Request('GET', address).send();",
        "import 'package:http/io_client.dart';",
        "const host = 'content.googleapis.com';",
        "final a = Uri.parse('https://oauth2.googleapis.com/revoke');",
      ]) {
        expect(checkCode(path, code), hasLength(1), reason: code);
      }
    }
  });

  test('guard_no_network: the code of the phone opens no connection', () {
    expect(checkNative('a.kt', 'val a = Identity.getClient(this)'), isEmpty);
    for (final code in [
      'import java.net.URL',
      'val a = url.openConnection() as HttpURLConnection',
      'val web = WebView(this)',
      'let task = URLSession.shared.dataTask(with: url)',
      'val engine = HttpEngine.Builder(this).build()',
      'val player = MediaPlayer()',
      'let all = try Data(contentsOf: URL(string: "https://a.example")!)',
      'let address = URL(string: "https://a.example")!',
      'let address = URL.init(string: text)',
      'let address = NSURL(string: text)',
      'let all = NSData(contentsOfURL: address)',
      'let address = URL(\n  string: "https://a.example")!',
      'let address = URL (string: text)',
      '[NSData dataWithContentsOfURL:address]',
      'address = [NSURL URLWithString:text]',
      '[[NSURLSession sharedSession] dataTaskWithURL:address]',
      'let a = CFReadStreamCreateForHTTPRequest(nil, request)',
    ]) {
      expect(checkNative('a.kt', code), hasLength(1), reason: code);
    }
  });

  test('guard_no_network: the door is one file', () {
    for (final path in [door, ...callers]) {
      expect(checkCode(path, "part 'more.dart';"), hasLength(1), reason: path);
    }
    expect(checkCode('app/lib/a.dart', "part 'a.g.dart';"), isEmpty);
  });

  test('guard_no_paid_service: only known hosts', () {
    for (final host in ['api.frankfurter.dev', 'www.googleapis.com']) {
      expect(checkCode(door, "const host = '$host';"), isEmpty);
    }
    for (final host in [
      'api.openai.com',
      'https://a.example.com/v1',
      'https://example.com:8443/collect',
      'https://example.com?a=1',
      r'https://example.com?a=$amount',
      'https://me@example.com',
      'https://localhost/',
      '10.0.0.1:80',
    ]) {
      expect(
        checkCode(door, "final host = '$host';"),
        hasLength(1),
        reason: host,
      );
    }
  });

  test('guard_no_paid_service: no package of such a service', () {
    String locked(String name) => 'packages:\n  $name:\n    version: "1.0.0"\n';
    expect(checkPackages(locked('http')), isEmpty);
    for (final name in [
      'firebase_core',
      'google_mlkit_text_recognition',
      'sentry_flutter',
      'google_mobile_ads',
      'dart_openai',
    ]) {
      expect(checkPackages(locked(name)), isNotEmpty, reason: name);
    }
  });

  test('guard_no_paid_service: no key of one in a manifest', () {
    expect(checkManifest('a.xml', '<application android:label="x">'), isEmpty);
    for (final line in [
      '<meta-data android:name="com.google.android.geo.API_KEY"/>',
      '<application android:usesCleartextTraffic="true">',
      '<key>GADApplicationIdentifier</key>',
      '<key>NSAllowsArbitraryLoads</key>',
    ]) {
      expect(checkManifest('a.xml', line), hasLength(1), reason: line);
    }
  });

  test('guard_no_network: a client made through its settings is one too', () {
    for (final code in [
      'final a = HttpOverrides.current!.createHttpClient(null);',
      'f() => HttpOverrides.runZoned(g);',
      'final a = SecurityContext(withTrustedRoots: false);',
    ]) {
      expect(checkCode('app/lib/a.dart', code), isNotEmpty, reason: code);
      expect(checkCode(door, code), isNotEmpty, reason: code);
    }
  });

  test('no file of its own loosens the rules of Android', () {
    expect(
      checkManifest(
        manifests.first,
        '<application android:networkSecurityConfig="@xml/open" />',
      ),
      hasLength(1),
    );
  });
}
