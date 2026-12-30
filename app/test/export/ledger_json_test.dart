import 'dart:convert';
import 'dart:io';

import 'package:expense_manager/export/ledger_json.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('says its version and has one list for each table', () {
    final rows = [
      {'id': 'a', 'note': 'une ligne\net une autre, "ici"'},
      {'id': 'b', 'note': null},
    ];
    final text = utf8.decode(
      exportedJson((
        version: 10,
        tables: {
          'transaction': utf8.encode(
            [for (final row in rows) '${jsonEncode(row)}\n'].join(),
          ),
          'tag': utf8.encode(''),
          'payee': utf8.encode('{"id":"c"}\n'),
        },
      )),
    );
    expect(jsonDecode(text), {
      'app': 'expense_manager',
      'app_version': appVersion,
      'schema_version': 10,
      'tables': {
        'transaction': rows,
        'tag': <Object?>[],
        'payee': [
          {'id': 'c'},
        ],
      },
    });
  });

  test('the version it says is the one of the app', () {
    expect(
      File('pubspec.yaml').readAsLinesSync(),
      contains(startsWith('version: $appVersion+')),
    );
  });
}
