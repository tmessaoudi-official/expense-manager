import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/month_repository.dart';
import 'package:store/src/repositories/moved.dart';
import 'package:store/src/repositories/repayment_repository.dart';

/// What a row is found by, besides its payee: null when it has no text. The
/// category it had in another app is one (`ENG-043`).
String? searchTextOf({
  required String? note,
  required String? rawText,
  required String? formerCategory,
}) {
  final text = [
    for (final part in [note, rawText, formerCategory])
      if (part != null) foldName(part),
  ].where((part) => part.isNotEmpty).join('\n');
  return text.isEmpty ? null : text;
}

typedef FoundRows = ({
  List<String> ids,
  int count,
  int loans,
  int corrections,
  List<FilterTotal> totals, //
});

/// The rows an [EntryFilter] asks for (`LED-009`).
extension Search on StoreDatabase {
  /// A transfer is shown by the row that left, unless only the one that arrived
  /// was asked for.
  static const _isOne =
      '(peer IS NULL OR amount < 0 OR peer NOT IN (SELECT id FROM hit))';

  /// How many entries there are: a transfer is one.
  Future<int> countOf(EntryFilter filter) async {
    final hits = await _hits(filter);
    final row = await customSelect(
      'WITH hit AS MATERIALIZED (${hits.sql}) '
      'SELECT count(*) AS n FROM hit WHERE $_isOne',
      variables: hits.values,
    ).getSingle();
    return row.read<int>('n');
  }

  /// The identifiers of the first [limit] entries, newest first; how many there
  /// are; and what all of them come to, in each currency of the accounts. What
  /// was lent, or only corrected a balance, is in the list, and in no sum.
  Future<FoundRows> search(EntryFilter filter, {required int limit}) async {
    final hits = await _hits(filter);
    final page = await customSelect(
      '''
WITH hit AS MATERIALIZED (${hits.sql})
SELECT id, count(*) OVER () AS n,
  count(*) FILTER (WHERE ${isLoan('hit')}) OVER () AS loans,
  count(*) FILTER (WHERE ${isUnexplained('hit')}) OVER () AS corrections
FROM hit
WHERE $_isOne
ORDER BY date DESC, created_at DESC, id DESC LIMIT ?''',
      variables: [...hits.values, Variable(limit)],
    ).get();
    return (
      ids: [for (final row in page) row.read<String>('id')],
      count: page.isEmpty ? 0 : page.first.read<int>('n'),
      loans: page.isEmpty ? 0 : page.first.read<int>('loans'),
      corrections: page.isEmpty ? 0 : page.first.read<int>('corrections'),
      totals: page.isEmpty
          ? const <FilterTotal>[]
          : await _totals(filter, hits),
    );
  }

  Future<List<FilterTotal>> _totals(EntryFilter filter, _Condition hits) async {
    // Of a divided purchase, only the parts that are asked for.
    final parts = _partOf(filter);
    final sum = parts == null
        ? 'amount'
        : '(SELECT sum(s.amount_minor) ' // one currency: that of its row
              'FROM transaction_split s '
              'WHERE s.transaction_id = hit.id AND s.deleted_at IS NULL '
              'AND ${parts.sql})';
    final rows = await customSelect(
      """
WITH hit AS MATERIALIZED (${hits.sql})
SELECT currency, sum($sum) AS total, sum(fx_status = 'estimated') AS estimated,
  sum(fx_status = 'unconverted') AS unconverted
FROM hit WHERE NOT ${isAside('hit')}
GROUP BY currency ORDER BY currency""",
      variables: [...hits.values, ...?parts?.values],
    ).get();
    final back = await _paidBack(hits, parts);
    return [
      for (final row in rows)
        if (Currency.of(row.read<String>('currency')) case final currency)
          FilterTotal(
            total: Money(row.read<int>('total'), currency),
            paidBack: back[currency.code] ?? Money.zero(currency),
            estimated: row.read<int>('estimated'),
            unconverted: row.read<int>('unconverted'),
          ),
    ];
  }

  /// What came back for the purchases among the [hits], by currency: only for
  /// their [parts], when some are asked for.
  Future<Map<String, Money>> _paidBack(
    _Condition hits,
    _Condition? parts,
  ) async {
    const repaid =
        'SELECT repays_transaction_id FROM "transaction" '
        'WHERE repays_transaction_id IS NOT NULL';
    final which =
        'p.id IN ($repaid) AND p.id IN (SELECT id FROM (${hits.sql}))';
    final sums = await cameBack(which, hits.values);
    if (sums.isEmpty) return const {};
    final rows = await customSelect(
      'SELECT s.transaction_id AS id, s.amount_minor AS amount, '
      // Of a part without a category, SQL says neither yes nor no.
      'IFNULL(${parts?.sql ?? '1'}, 0) AS is_asked FROM transaction_split s '
      'WHERE s.deleted_at IS NULL '
      'AND s.transaction_id IN (SELECT value FROM json_each(?)) '
      'ORDER BY s.transaction_id, s.sort_order',
      variables: [
        ...?parts?.values,
        Variable(jsonEncode([...sums.keys])),
      ],
    ).get();
    final paid = <String, List<Money>>{};
    final asked = <String, List<bool>>{};
    for (final row in rows) {
      final id = row.read<String>('id');
      final back = sums[id]?.back;
      if (back == null) continue;
      (paid[id] ??= []).add(Money(row.read<int>('amount'), back.currency));
      (asked[id] ??= []).add(row.read<bool>('is_asked'));
    }
    final found = <String, Money>{};
    for (final MapEntry(key: id, value: all) in paid.entries) {
      for (final (index, cost) in lessBack(all, sums[id]!.back).indexed) {
        if (!asked[id]![index]) continue;
        final code = cost.currency.code;
        final before = found[code] ?? Money.zero(cost.currency);
        found[code] = before + cost - all[index];
      }
    }
    return found;
  }

  /// One pass over the table. A plus sign keeps an index out of it: an account
  /// can hold every row, and fetching them one by one takes four times as long.
  Future<_Condition> _hits(EntryFilter filter) async {
    final conditions = [
      const _Condition('t.deleted_at IS NULL'),
      // The purchase is there, whole.
      const _Condition('t.rest_of_id IS NULL'),
      for (final word in filter.words)
        _Condition(
          '(instr(t.search_text, ?) > 0 '
          'OR t.payee_id IN (SELECT value FROM json_each(?)) '
          // A loan has no payee: its person is who it is with.
          'OR ${isLoan('t')} AND t.id IN (SELECT s.transaction_id '
          'FROM transaction_split s WHERE s.deleted_at IS NULL '
          'AND s.person_id IN (SELECT value FROM json_each(?))) '
          'OR t.event_id IN (SELECT value FROM json_each(?)) '
          'AND ${isInEvent('t')})',
          [
            Variable(word),
            Variable(await _payeesWith(word)),
            Variable(await _peopleWith(word)),
            Variable(await _eventsWith(word)),
          ],
        ),
      if (filter.from case final day?)
        _Condition('t.date >= ?', [Variable('$day')]),
      if (filter.to case final day?)
        _Condition('t.date <= ?', [Variable('$day')]),
      if (filter.accountId case final id?)
        _Condition(
          '(+t.account_id = ? OR t.id IN (SELECT c.rest_of_id '
          'FROM "transaction" c WHERE c.rest_of_id IS NOT NULL '
          'AND c.deleted_at IS NULL AND +c.account_id = ?))',
          [Variable(id), Variable(id)],
        ),
      if (filter.ids case final ids?)
        _Condition('t.id IN (SELECT value FROM json_each(?))', [
          Variable(jsonEncode(ids)),
        ]),
      if (filter.status case final status?)
        _Condition('+t.status = ?', [
          Variable(transactionTable.status.converter.toSql(status)),
        ]),
      if (filter.tag case final tag?)
        _Condition(
          't.id IN (SELECT l.transaction_id FROM transaction_tag l '
          'JOIN tag g ON g.id = l.tag_id '
          'WHERE l.deleted_at IS NULL AND g.name = ?)',
          [Variable(tag)],
        ),
      if (filter.isAwaited)
        _Condition('t.id IN (SELECT value FROM json_each(?))', [
          Variable(jsonEncode([...(await awaited()).keys])),
        ]),
      if (filter.eventId case final id?)
        _Condition('(t.event_id = ? AND ${isInEvent('t')})', [Variable(id)]),
      if (filter.isToReview) const _Condition('+t.is_to_review = 1'),
      if (filter.isUncategorised) ...[
        // What moves money, pays it back or is a fee needs none.
        const _Condition(
          't.is_history = 0 AND t.transfer_peer_id IS NULL '
          'AND t.fee_of_id IS NULL AND t.repays_transaction_id IS NULL '
          'AND t.account_id IN '
          '(SELECT id FROM account WHERE archived_at IS NULL)',
        ),
        _hasPartIn(
          const _Condition(
            '(s.category_id IS NULL OR s.category_id IN (SELECT id '
            "FROM category WHERE system_key = 'uncategorised'))",
          ),
        ),
      ],
      if (filter.figure case final figure?)
        _Condition('t.id IN (SELECT value FROM json_each(?))', [
          Variable(jsonEncode([...await behind(figure)])),
        ]),
      if (filter.line case final line?)
        _Condition('t.id IN (SELECT value FROM json_each(?))', [
          Variable(jsonEncode([...await countedIn(line)])),
        ]),
      if (_partOf(filter) case final part?) _hasPartIn(part),
      ?_amount(filter),
    ];
    return _Condition(
      'SELECT t.id, t.date, t.created_at, t.transfer_peer_id AS peer, '
      't.currency, t.fx_status, t.amount_minor AS amount '
      'FROM "transaction" t WHERE '
      '${conditions.map((one) => one.sql).join(' AND ')}',
      [for (final one in conditions) ...one.values],
    );
  }

  /// There are hundreds of payees for thousands of rows: their names are folded
  /// here, and no copy of them can be forgotten when one is renamed.
  Future<String> _payeesWith(String word) async {
    final query = selectOnly(payeeTable)
      ..addColumns([payeeTable.id, payeeTable.displayName]);
    return jsonEncode([
      for (final row in await query.get())
        if (foldName(row.read(payeeTable.displayName)!).contains(word))
          row.read(payeeTable.id),
    ]);
  }

  Future<String> _peopleWith(String word) async {
    final query = selectOnly(personTable)
      ..addColumns([personTable.id, personTable.name]);
    return jsonEncode([
      for (final row in await query.get())
        if (foldName(row.read(personTable.name)!).contains(word))
          row.read(personTable.id),
    ]);
  }

  Future<String> _eventsWith(String word) async {
    final query = select(eventTable)..where((row) => row.deletedAt.isNull());
    return jsonEncode([
      for (final row in await query.get())
        if (foldName(row.name).contains(word)) row.id,
    ]);
  }

  /// What one part must be: of the category, and for the person.
  _Condition? _partOf(EntryFilter filter) {
    final asked = [
      if (filter.categoryId case final id?) _isIn(id),
      if (filter.personId case final id?)
        _Condition('IFNULL(s.person_id = ?, 0)', [Variable(id)]),
    ];
    return asked.isEmpty
        ? null
        : _Condition(asked.map((one) => one.sql).join(' AND '), [
            for (final one in asked) ...one.values,
          ]);
  }

  _Condition _hasPartIn(_Condition part) => _Condition(
    't.id IN (SELECT s.transaction_id FROM transaction_split s '
    'WHERE s.deleted_at IS NULL AND ${part.sql})',
    part.values,
  );

  /// A part without a category belongs to the one that says so, and to its
  /// group.
  _Condition _isIn(String categoryId) => _Condition(
    '(s.category_id IN (SELECT id FROM category WHERE id = ? OR parent_id = ?) '
    'OR s.category_id IS NULL AND EXISTS (SELECT 1 FROM category '
    "WHERE system_key = 'uncategorised' AND (id = ? OR parent_id = ?)))",
    List.filled(4, Variable(categoryId)),
  );

  /// What the account paid, or what the merchant charged.
  _Condition? _amount(EntryFilter filter) {
    if (filter.least == null && filter.most == null) {
      final code = filter.currency?.code;
      return code == null
          ? null
          : _Condition('(t.currency = ? OR t.original_currency = ?)', [
              Variable(code),
              Variable(code),
            ]);
    }
    final paid = _side(filter, 't.currency', 't.amount_minor');
    final charged = _side(
      filter,
      't.original_currency',
      't.original_amount_minor',
    );
    // Without a rate, the account has paid nothing that is known.
    return _Condition(
      "(t.fx_status <> 'unconverted' AND ${paid.sql} OR ${charged.sql})",
      [...paid.values, ...charged.values],
    );
  }

  _Condition _side(EntryFilter filter, String currency, String amount) {
    final code = filter.currency?.code;
    return _Condition(
      [
        '$currency IS NOT NULL',
        if (code != null) '$currency = ?',
        if (filter.least case final least?)
          'abs($amount) >= ${_minor(currency, (e) => least.shift(e).ceil())}',
        if (filter.most case final most?)
          'abs($amount) <= ${_minor(currency, (e) => most.shift(e).floor())}',
      ].join(' AND '),
      [if (code != null) Variable(code)],
    );
  }

  /// A bound in the minor units of each row's own currency.
  String _minor(String currency, Decimal Function(int exponent) bound) {
    String number(int exponent) {
      final value = bound(exponent).toBigInt();
      final largest = BigInt.from(largestAmount) + BigInt.one;
      return '${value > largest ? largest : value}';
    }

    final others = <int, List<String>>{};
    for (final one in Currency.all) {
      if (one.storageExponent != 2) {
        others.putIfAbsent(one.storageExponent, () => []).add("'${one.code}'");
      }
    }
    return [
      'CASE',
      for (final MapEntry(:key, :value) in others.entries)
        'WHEN $currency IN (${value.join(', ')}) THEN ${number(key)}',
      'ELSE ${number(2)} END',
    ].join(' ');
  }
}

/// A piece of SQL with the values of its question marks.
final class _Condition {
  const new(this.sql, [this.values = const []]);

  final String sql;
  final List<Variable> values;
}
