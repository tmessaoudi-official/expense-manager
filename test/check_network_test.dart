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
    ]) {
      expect(checkCode('app/lib/ui/a.dart', code), hasLength(1), reason: code);
    }
    expect(checkCode('app/lib/ui/a.dart', "import 'dart:io';"), isEmpty);
    // Not even there without the package that is meant for it.
    expect(checkCode(door, 'final client = HttpClient();'), hasLength(1));
    expect(checkCode(door, "import 'package:http/http.dart';"), isEmpty);
  });

  test('guard_no_paid_service: only sources of rates', () {
    expect(checkCode(door, "const host = 'api.frankfurter.dev';"), isEmpty);
    for (final host in ['api.openai.com', 'https://a.example.com/v1']) {
      expect(checkCode(door, "const host = '$host';"), hasLength(1));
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
}
