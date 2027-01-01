import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/setting_repository.dart';

/// The parts whose category somebody chose, since the user last asked to learn
/// from then on (`RUL-004`). A ledger of before kept no moment of a choice.
final _chosen =
    'FROM transaction_split s '
    'JOIN "transaction" t ON t.id = s.transaction_id '
    'LEFT JOIN payee p ON p.id = t.payee_id '
    'WHERE s.deleted_at IS NULL AND t.deleted_at IS NULL '
    // The app itself chose what a fee and the difference of a count are for.
    'AND t.fee_of_id IS NULL AND NOT EXISTS (SELECT 1 FROM cash_count c '
    'WHERE c.adjustment_transaction_id = t.id) '
    'AND s.category_id IS NOT NULL '
    'AND COALESCE(s.confirmed_at, s.created_at) > '
    'COALESCE((SELECT CAST(value AS INTEGER) FROM setting '
    "WHERE key = '$_since'), 0)";

final String _since = SettingKey.learnsSince.key;

/// Those that the user chose or confirmed, or that came from another app: the
/// only ones that teach (`ENG-026` rule 2).
final _teaching =
    "$_chosen AND CASE s.category_source WHEN 'user' THEN 1 "
    "WHEN 'imported' THEN t.date >= COALESCE( "
    "(SELECT value FROM setting WHERE key = '$_importedSince'), '') "
    'ELSE s.confirmed_at IS NOT NULL END';

/// The first day whose entries of another app say how the user lives.
final String _importedSince = SettingKey.importedSince.key;

extension CategoryHistory on StoreDatabase {
  /// How often each of [words], or every word, went with each category. The
  /// label of an entry is the text of the bank, or the name of the payee.
  ///
  /// Counted each time it is asked: no write has to keep it right.
  Future<WordHits> wordHits([Set<String>? words]) async {
    final rows = await customSelect(
      'SELECT w.value AS word, l.category_id, SUM(l.times) AS hits FROM '
      '(SELECT COALESCE(t.description_raw, p.display_name) AS label, '
      's.category_id, COUNT(*) AS times $_teaching GROUP BY 1, 2) l, '
      'json_each(category_words(l.label)) w '
      'WHERE ?1 IS NULL OR w.value IN (SELECT value FROM json_each(?1)) '
      'GROUP BY 1, 2',
      variables: [
        Variable(words == null ? null : jsonEncode([...words])),
      ],
    ).get();
    final hits = <String, Map<String, int>>{};
    for (final row in rows) {
      final word = hits[row.read<String>('word')] ??= {};
      word[row.read<String>('category_id')] = row.read<int>('hits');
    }
    return hits;
  }

  /// How many parts of the payee the user put in the category by hand.
  Future<int> timesChosen(String payeeId, String categoryId) async {
    final row = await customSelect(
      "SELECT COUNT(*) AS times $_chosen AND s.category_source = 'user' "
      'AND t.payee_id = ?1 AND s.category_id = ?2',
      variables: [Variable(payeeId), Variable(categoryId)],
    ).getSingle();
    return row.read<int>('times');
  }

  /// What is known of each payee on the day [today].
  Future<Map<String, PayeeMemory>> payeeMemories(Day today) async {
    final confirmed = <String, Map<String, int>>{};
    final rows = await customSelect(
      'SELECT t.payee_id, s.category_id, COUNT(*) AS times $_teaching '
      'AND t.payee_id IS NOT NULL AND t.date >= ?1 GROUP BY 1, 2',
      variables: [Variable('${Day(today.year - 1, today.month, today.day)}')],
    ).get();
    for (final row in rows) {
      final payee = confirmed[row.read<String>('payee_id')] ??= {};
      payee[row.read<String>('category_id')] = row.read<int>('times');
    }
    return {
      for (final row in await select(payeeTable).get())
        row.id: PayeeMemory(
          defaultCategoryId: row.defaultCategoryId,
          confirmed: confirmed[row.id] ?? const {},
        ),
    };
  }
}

/// Finds the categories of the entries that come in together. What it knows is
/// what the ledger held before them: they do not teach each other.
final class Categoriser {
  const new _(this._memories, this._hits, this._starter, this._open);

  final Map<String, PayeeMemory> _memories;
  final WordHits _hits;

  /// What the words of the app's own list point to.
  final Map<String, Set<String>> _starter;

  /// The categories that were not archived, by their kind.
  final Map<CategoryKind, Set<String>> _open;

  /// Reads what is needed for entries with these [labels].
  static Future<Categoriser> read(
    StoreDatabase db, {
    required Day today,
    required Iterable<String> labels,
  }) async {
    final words = {for (final label in labels) ...categoryWords(label)};
    final categories = {
      for (final row in await db.select(db.categoryTable).get()) row.id: row,
    };
    final open = <CategoryKind, Set<String>>{};
    final seeds = <String, String>{};
    for (final row in categories.values) {
      if (row.deletedAt == null && row.archivedAt == null) {
        (open[row.kind] ??= {}).add(row.id);
      }
      if (row.seedKey case final key?) {
        var now = row;
        while (now.mergedIntoId != null) {
          now = categories[now.mergedIntoId]!;
        }
        seeds[key] = now.id;
      }
    }
    return Categoriser._(
      await db.payeeMemories(today),
      await db.wordHits(words),
      {
        for (final word in words)
          if (seeds[starterCategories[word]] case final id?) word: {id},
      },
      open,
    );
  }

  /// Money that leaves is an expense and money that comes in an income, as in
  /// the form where an entry is typed: a guess never says otherwise. [kind]
  /// says it when the amount is not known yet.
  Categorised find(
    RuleSubject entry, {
    required String? payeeId,
    CategoryKind? kind,
  }) {
    final direction =
        kind ??
        (entry.amount.isNegative ? CategoryKind.expense : CategoryKind.income);
    final open = _open[direction] ?? const {};
    return categorise(
      entry,
      payeeId: payeeId,
      rules: const [],
      memoryOf: (id) => _memories[id],
      askTheWords: () => askWords(
        categoryWords(entry.description ?? entry.payee ?? ''),
        labels: _hits,
        starter: _starter,
        isOpen: open.contains,
      ),
      isOpen: open.contains,
    );
  }
}
