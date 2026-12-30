import 'dart:math' as math;

import 'package:engines/src/imports/source_cell.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/amount_parser.dart';
import 'package:engines/src/money/amount_tokens.dart';
import 'package:engines/src/money/currency.dart';

/// What a column of a statement can hold. The names are the ones
/// `ImportProfile.column_map` keeps.
enum StatementField {
  day('date'),
  amount('amount'),
  debit('debit'),
  credit('credit'),

  /// Which way the money went, of amounts that have no sign.
  direction('direction'),
  label('label'),
  reference('ref'),
  balance('balance');

  new(this.key);

  final String key;
}

/// The two texts of a column of direction: money that left, money that came in.
typedef Directions = ({String debit, String credit});

/// How the rows of a file are to be read.
final class StatementLayout {
  const new({
    required this.columns,
    this.firstRow = 0,
    this.dayOrder,
    this.decimalMark,
    this.isInverted = false,
    this.directions,
  });

  /// The place of each field, from 0.
  final Map<StatementField, int> columns;

  /// The first row that holds a movement, from 0: what is above is the header
  /// and what the bank says before it.
  final int firstRow;

  /// Null when it is not known. A date of Excel needs none.
  final DayOrder? dayOrder;

  /// Null when it is not known. A number of Excel needs none.
  final String? decimalMark;

  /// The file counts what was spent as above zero.
  final bool isInverted;

  /// What the cells of [StatementField.direction] say.
  final Directions? directions;

  /// It has a day and an amount, in one column or in two.
  bool get isComplete =>
      columns.containsKey(StatementField.day) &&
      (columns.containsKey(StatementField.amount) ||
          columns.containsKey(StatementField.debit) ||
          columns.containsKey(StatementField.credit)) &&
      (directions != null || !columns.containsKey(StatementField.direction));

  StatementLayout copyWith({
    Map<StatementField, int>? columns,
    int? firstRow,
    DayOrder? dayOrder,
    String? decimalMark,
    bool? isInverted,
    Directions? directions,
  }) => StatementLayout(
    columns: columns ?? this.columns,
    firstRow: firstRow ?? this.firstRow,
    dayOrder: dayOrder ?? this.dayOrder,
    decimalMark: decimalMark ?? this.decimalMark,
    isInverted: isInverted ?? this.isInverted,
    directions: directions ?? this.directions,
  );
}

/// What only the user can say.
enum OpenQuestion {
  columns,
  dayOrder,
  decimalMark,

  /// No amount is below zero: they may be what was spent, or another column
  /// says which way each one went.
  sign,
}

typedef LayoutGuess = ({
  StatementLayout layout,
  Set<OpenQuestion> open,

  /// The rows name more than one account: no statement (`ENG-015` rule 9).
  bool isOfSeveral,
});

/// The cell of [row] in [column]. A row may be shorter than the others.
SourceCell cellOf(SourceRow row, int? column) =>
    column != null && column < row.cells.length
    ? row.cells[column]
    : const TextCell('');

/// Proposes how to read [rows]. What it cannot tell for sure is left open: a
/// wrong month or a thousandfold amount would look right.
LayoutGuess guessLayout(
  List<SourceRow> rows, {
  required Currency currency,
  required String country,
}) {
  bool isAmount(SourceCell cell) =>
      cell is NumberCell ||
      cell is TextCell &&
          cell.text.contains(_digit) &&
          !_isDay(cell) &&
          (parseAmount(
                cell.text,
                country: country,
                accountCurrency: currency,
              )?.rest.isEmpty ??
              false);

  final header = rows.indexWhere((row) => _named(row).isComplete);
  final first = header >= 0
      ? header + 1
      : rows.indexWhere(
          (row) => row.cells.any(_isDay) && row.cells.any(isAmount),
        );
  if (first < 0) {
    return (
      layout: const StatementLayout(columns: {}),
      open: const {OpenQuestion.columns},
      isOfSeveral: false,
    );
  }
  final lines = rows.sublist(first);
  final columns = header >= 0
      ? _named(rows[header]).columns
      : _shaped(lines, isAmount);
  final hasNoSign = switch (columns[StatementField.amount]) {
    final column? => !lines.any((row) => _isBelowZero(cellOf(row, column))),
    null => false,
  };
  final directions = hasNoSign
      ? _directionOf(
          lines,
          columns,
          isAmount,
          header: header >= 0 ? rows[header] : null,
        )
      : null;
  if (directions case (:final column, texts: _)) {
    columns
      ..removeWhere((_, other) => other == column)
      ..[StatementField.direction] = column;
  }
  if (!columns.containsKey(StatementField.label)) {
    final label = _wordiest(lines, columns.values.toSet());
    if (label != null) columns[StatementField.label] = label;
  }
  final layout = StatementLayout(
    columns: columns,
    firstRow: first,
    directions: directions?.texts,
  );

  final days = _orderOf([
    for (final row in lines)
      if (cellOf(row, columns[StatementField.day]) case TextCell(:final text)
          when text.trim().isNotEmpty)
        text,
  ]);
  final marks = _markOf([
    for (final row in lines)
      for (final field in _amounts)
        if (cellOf(row, columns[field]) case TextCell(:final text)) text,
  ]);
  return (
    layout: layout.copyWith(dayOrder: days.order, decimalMark: marks.mark),
    open: {
      if (!layout.isComplete) OpenQuestion.columns,
      if (!days.isSure) OpenQuestion.dayOrder,
      if (!marks.isSure) OpenQuestion.decimalMark,
      if (hasNoSign && directions == null) OpenQuestion.sign,
    },
    isOfSeveral: header >= 0 && _namesSeveral(rows[header], lines),
  );
}

/// The texts that banks write in a column of direction. Which one is money that
/// left can not be told from others.
const List<Directions> _pairs = [
  (debit: 'D', credit: 'C'),
  (debit: 'Débit', credit: 'Crédit'),
  (debit: 'DB', credit: 'CR'),
  (debit: 'DR', credit: 'CR'),
  (debit: '-', credit: '+'),
];

/// A text of a column of direction, whatever its case, accents and dash.
String foldDirection(String text) =>
    foldName(text).replaceFirst(RegExp('^[$_dashes]\$'), '-');

/// The column where each movement has one of two texts, and what they are. One
/// of the two may be missing, as all the money may have gone one way: then the
/// header has to say what the column is, as "C" may be anything. A column with
/// a name that says it goes before the others. Null when several are left that
/// do not agree: the user says.
({int column, Directions texts})? _directionOf(
  List<SourceRow> rows,
  Map<StatementField, int> columns,
  bool Function(SourceCell) isAmount, {
  required SourceRow? header,
}) {
  final moves = [
    for (final row in rows)
      if (_isDay(cellOf(row, columns[StatementField.day])) &&
          isAmount(cellOf(row, columns[StatementField.amount])))
        row,
  ];
  if (moves.isEmpty) return null;
  final width = moves.map((row) => row.cells.length).reduce(math.min);
  final named = <_Ways>[];
  final others = <_Ways>[];
  for (var column = 0; column < width; column++) {
    final name = header == null ? '' : foldName(cellOf(header, column).text);
    if (_isOfCard.hasMatch(name) || _isOfBalance.hasMatch(name)) continue;
    final ways = _waysOf(moves, column);
    if (ways == null) continue;
    if (_saysDirection.hasMatch(name)) {
      named.add(ways);
    } else if (ways.isOut.toSet().length == 2) {
      others.add(ways);
    }
  }
  final found = named.isEmpty ? others : named;
  if (found.isEmpty) return null;
  final first = found.first;
  bool agrees(_Ways other) => moves.indexed.every(
    (move) => other.isOut[move.$1] == first.isOut[move.$1],
  );
  if (!found.every(agrees)) return null;
  return (column: first.column, texts: first.texts);
}

/// What a column says of each movement.
typedef _Ways = ({int column, Directions texts, List<bool> isOut});

_Ways? _waysOf(List<SourceRow> moves, int column) {
  final seen = <String, String>{};
  final all = <String>[];
  for (final row in moves) {
    final text = row.cells[column].text.trim();
    final folded = foldDirection(text);
    seen.putIfAbsent(folded, () => text);
    all.add(folded);
  }
  for (final (:debit, :credit) in _pairs) {
    final (out, into) = (foldDirection(debit), foldDirection(credit));
    if (seen.keys.every((text) => text == out || text == into)) {
      return (
        column: column,
        texts: (debit: seen[out] ?? debit, credit: seen[into] ?? credit),
        isOut: [for (final text in all) text == out],
      );
    }
  }
  return null;
}

/// Also in a name that is written in one word, `payment_direction` say.
const _direction = '(?<![a-z])sens(?![eio])|direction';

final _isDirection = RegExp(_direction);

final _saysDirection = RegExp(
  r'^(?:sens|direction|signes?|sign|d[br]? ?\W? ?cr?|cr? ?\W? ?d[br]?)$|'
  '$_direction|'
  r'\bdebit\b.*\bcredit\b|\bcredit\b.*\bdebit\b',
);

/// The side of what is left on the account says nothing of the movement.
final _isOfBalance = RegExp('solde|balance');

/// A card, an account and a way to pay are of debit or of credit too. A name
/// may be written in one word.
final _isOfCard = RegExp(
  '^(?!.*(?:$_direction)).*'
  '(?:carte|card|compte|account|paiement|payment|reglement|'
  '(?<![a-z])cb(?![a-z]))',
);

/// With any sign that is one: a minus before or after, or brackets.
bool _isBelowZero(SourceCell cell) => _minus.hasMatch(cell.text.trim());

final _minus = RegExp('^[$_dashes(]|[$_dashes]\\D*\$');
const _dashes = '\\-\u2010-\u2015\u2212';

const List<StatementField> _amounts = [
  StatementField.amount,
  StatementField.debit,
  StatementField.credit,
];

final RegExp _digit = RegExp(r'\d');

bool _isDay(SourceCell cell) =>
    cell is DayCell ||
    cell is TextCell &&
        DayOrder.values.any((order) => order.read(cell.text) != null);

/// The words of a header, without case or accents, best first.
final Map<StatementField, List<RegExp>> _words = {
  StatementField.day: [
    RegExp(r'\bdate ?op|\bdate\b.*\b(?:operation|transaction|achat)'),
    RegExp(r'^date$'),
    RegExp(r'\bdate\b(?!.*\b(?:valeur|value)\b)'),
    RegExp(r'\bdate ?val|\bdate\b'),
  ],
  StatementField.balance: [RegExp(r'\b(?:solde|(?:account)?balance)\b')],
  StatementField.amount: [
    RegExp(r'^(?!.*\b(?:debit|credit)).*\b(?:montants?|amount|somme)\b'),
    RegExp(r'\bdebit\b.*\bcredit\b'),
  ],
  StatementField.debit: [
    RegExp(
      r'\b(?:debits?|retraits?|sorties?|withdrawals?|paid out|money out)\b',
    ),
  ],
  StatementField.credit: [
    RegExp(r'\b(?:credits?|depots?|entrees?|deposits?|paid in|money in)\b'),
  ],
  StatementField.reference: [RegExp(r'\b(?:ref|references?)\b')],
  StatementField.label: [
    RegExp(r'\b(?:libelles?|label|description|designation|intitule)\b'),
    RegExp(
      r'\b(?:partner name|payee|merchant|beneficiaire|details?|narrative|memo|operations?|nature|communication|motif)\b',
    ),
  ],
};

final RegExp _account = RegExp(r'\b(?:comptes?|account|iban|rib)\b');

/// What the words of a header say. A column is one field: the first of the
/// list above that knows a word of it.
StatementLayout _named(SourceRow row) {
  final columns = <StatementField, int>{};
  final ranks = <StatementField, int>{};
  for (final (column, cell) in row.cells.indexed) {
    if (cell is! TextCell || _isDay(cell)) continue;
    final name = foldName(cell.text);
    for (final MapEntry(key: field, value: words) in _words.entries) {
      final rank = words.indexWhere((word) => word.hasMatch(name));
      if (rank < 0) continue;
      // The side of the balance is not the balance.
      if (field == .balance && _isDirection.hasMatch(name)) break;
      if (rank < (ranks[field] ?? words.length)) {
        ranks[field] = rank;
        columns[field] = column;
      }
      break;
    }
  }
  return StatementLayout(columns: columns);
}

/// Whether a column of accounts in [lines] holds more than one.
bool _namesSeveral(SourceRow header, List<SourceRow> lines) {
  final column = header.cells.indexWhere(
    (cell) => _account.hasMatch(foldName(cell.text)),
  );
  if (column < 0) return false;
  final names = {
    for (final row in lines)
      if (cellOf(row, column) case final cell when !cell.isEmpty)
        foldName(cell.text),
  };
  return names.length > 1;
}

/// What the rows look like, when no header says it. Several columns of amounts
/// could be anything, and are left to the user.
Map<StatementField, int> _shaped(
  List<SourceRow> rows,
  bool Function(SourceCell) isAmount,
) {
  final width = rows.fold(
    0,
    (w, row) => row.cells.length > w ? row.cells.length : w,
  );
  bool isMostly(int column, bool Function(SourceCell) test) =>
      rows.where((row) => test(cellOf(row, column))).length * 2 > rows.length;
  final days = [
    for (var i = 0; i < width; i++)
      if (isMostly(i, _isDay)) i,
  ];
  final amounts = [
    for (var i = 0; i < width; i++)
      if (isMostly(i, isAmount)) i,
  ];
  return {
    StatementField.day: ?days.firstOrNull,
    StatementField.amount: ?amounts.length == 1 ? amounts.single : null,
  };
}

/// The column with the most letters among the ones that are free.
int? _wordiest(List<SourceRow> rows, Set<int> taken) {
  final letters = <int, int>{};
  for (final row in rows) {
    for (final (column, cell) in row.cells.indexed) {
      if (taken.contains(column) || cell is! TextCell) continue;
      final count = _letter.allMatches(cell.text).length;
      letters[column] = (letters[column] ?? 0) + count;
    }
  }
  int? best;
  for (final MapEntry(key: column, value: count) in letters.entries) {
    if (count > (best == null ? 0 : letters[best]!)) best = column;
  }
  return best;
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// The order that reads the most of [texts]. Two that read as many, and not the
/// same days, are a question.
({DayOrder? order, bool isSure}) _orderOf(List<String> texts) {
  if (texts.isEmpty) return (order: null, isSure: true);
  final read = {
    for (final order in DayOrder.values)
      order: [for (final text in texts) order.read(text)],
  };
  int count(DayOrder order) => read[order]!.nonNulls.length;
  final most = DayOrder.values.map(count).reduce((a, b) => a > b ? a : b);
  if (most == 0) return (order: null, isSure: false);
  final best = [
    for (final order in DayOrder.values)
      if (count(order) == most) order,
  ];
  final isSame = best.every(
    (order) => '${read[order]}' == '${read[best.first]}',
  );
  return isSame
      ? (order: best.first, isSure: true)
      : (order: null, isSure: false);
}

/// The decimal mark of a column. One amount that leaves no doubt speaks for the
/// others; two that disagree are a question.
({String? mark, bool isSure}) _markOf(List<String> texts) {
  final marks = <String>{};
  var isInDoubt = false;
  for (final text in texts) {
    final number = _number.firstMatch(
      text.replaceAll(RegExp('[$amountSpaces]'), ''),
    )?[0];
    if (number == null) continue;
    final found = [for (final m in _mark.allMatches(number)) m[0]!];
    if (found.isEmpty) continue;
    final last = found.last;
    if (found.length > 1) {
      final isRepeated = found.where((mark) => mark == last).length > 1;
      // "1.234.567" has groups, so its decimals would follow the other mark.
      marks.add(isRepeated ? (last == ',' ? '.' : ',') : last);
      continue;
    }
    final [whole, part] = number.split(last);
    if (part.length != 3 || whole.length > 3 || whole.startsWith('0')) {
      marks.add(last);
    } else {
      isInDoubt = true;
    }
  }
  return marks.length == 1
      ? (mark: marks.single, isSure: true)
      : (mark: null, isSure: marks.isEmpty && !isInDoubt);
}

final _number = RegExp(r'\d[\d.,]*\d');
final _mark = RegExp('[.,]');
