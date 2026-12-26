import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:sqlite3/sqlite3.dart';

/// What the statements of the ledger call beside the functions of SQLite.
///
/// `category_words(label)` is the list, in JSON, of the words that can say what
/// was bought. It runs beside the database, so that no text of twenty thousand
/// purchases crosses to the screen. The same labels come back at each count:
/// what each was cut into is kept.
void installFunctions(Database db) {
  final cut = <String, String>{};
  db.createFunction(
    functionName: 'category_words',
    argumentCount: const AllowedArgumentCount(1),
    deterministic: true,
    function: (arguments) => switch (arguments.first) {
      final String label => cut[label] ??= jsonEncode(
        categoryWords(label).toList(),
      ),
      _ => null,
    },
  );
}
