import 'dart:convert';
import 'dart:typed_data';

import 'package:store/store.dart';

/// The version of the app, as the file says it. A test compares it with
/// `pubspec.yaml`.
const appVersion = '0.1.0';

/// The whole ledger as one JSON text (`ENG-028` rule 9): one list for each
/// table, its rows as the tables have them.
Uint8List exportedJson(LedgerRows rows) {
  final file = BytesBuilder(copy: false);
  void write(String text) => file.add(utf8.encode(text));
  write(
    '{"app":"expense_manager","app_version":"$appVersion",'
    '"schema_version":${rows.version},"tables":{',
  );
  for (final (index, MapEntry(key: table, value: lines))
      in rows.tables.entries.indexed) {
    write('${index == 0 ? '' : ','}\n${jsonEncode(table)}:[');
    // Each row is a line already, and none holds a line break of its own.
    final held = Uint8List.fromList(lines);
    for (var i = 0; i < held.length - 1; i++) {
      if (held[i] == _lineEnd) held[i] = _comma;
    }
    file.add(held);
    write(']');
  }
  write('\n}}\n');
  return file.takeBytes();
}

const _lineEnd = 0x0a;
const _comma = 0x2c;
