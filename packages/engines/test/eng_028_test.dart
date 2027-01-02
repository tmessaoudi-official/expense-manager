import 'dart:convert';
import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

Money _m(int minor, String code) => Money(minor, Currency.of(code));
Day _d(int day, [int month = 3]) => Day(2026, month, day);

ExportedAccount _account(String name, String code, [int? opening]) => (
  name: name,
  currency: Currency.of(code),
  opening: opening == null ? null : _m(opening, code),
  openingDay: _d(1, 1),
);

final Map<String, ExportedAccount> _accounts = {
  'bank': _account('Compte courant', 'EUR'),
  'tunis': _account('Compte à Tunis', 'TND'),
};

const Map<String, ExportedCategory> _categories = {
  'food': (name: 'Alimentation', group: null),
  'bread': (name: 'Pain', group: 'Alimentation'),
};

Payment _spent(
  int minor, {
  String code = 'EUR',
  String? payee,
  String? note,
  Set<String> tags = const {},
  List<Split>? splits,
  ForeignAmount? foreign,
}) => Payment(
  id: 'one',
  accountId: code == 'EUR' ? 'bank' : 'tunis',
  day: _d(13),
  amount: _m(minor, code),
  splits: splits ?? [Split(amount: _m(minor, code), categoryId: 'bread')],
  payee: payee,
  note: note,
  tags: tags,
  foreign: foreign,
);

List<ExportRow> _rows(
  List<Entry> entries, [
  Map<String, ExportedAccount>? accounts,
  ExportScope scope = const ExportScope(),
]) => exportedRows(
  scope: scope,
  entries: entries,
  accounts: accounts ?? _accounts,
  categories: _categories,
);

/// The text of a file without its mark, which is looked at on its own.
String _csv(List<ExportRow> rows) => utf8.decode(exportedCsv(rows));

/// What a cell of the only row of a file holds.
String _cell(Entry entry, ExportColumn column) =>
    switch (_rows([entry]).single[column]) {
      null => '',
      ExportedDay(:final day) => '$day',
      ExportedAmount(:final written) => written,
      ExportedText(:final text) => text,
    };

/// A line of a file, its cells told by bars to be readable here.
String _line(String cells) =>
    cells.split('|').map((cell) => cell.trim()).join(',');

void main() {
  test('eng_028_v_1', () {
    final dinars = _spent(-14500, code: 'TND');
    expect(_cell(dinars, ExportColumn.amount), '14.500');
    expect(_cell(dinars, ExportColumn.currency), 'TND');
    final euros = _spent(-1230);
    expect(_cell(euros, ExportColumn.amount), '12.30');
    expect(_cell(euros, ExportColumn.currency), 'EUR');
  });

  test('eng_028_v_6', () {
    const note = 'du pain, "complet"\net du lait';
    expect(
      _csv(_rows([_spent(-100, note: note)])),
      contains('"du pain, ""complet""\net du lait"'),
    );
    // As the app reads any file of rows.
    final bytes = exportedCsv(_rows([_spent(-100, note: note)]));
    expect(formatOf(bytes), SourceFormat.text);
    final text = decodeText(bytes)!.text;
    expect(delimiterOf(text), ',');
    final read = splitRows(text, ',').last.cells;
    expect(read[ExportColumn.note.index].text, note);
  });

  test('eng_028_v_7', () {
    final text = _csv(_rows([_spent(-100, payee: '=SUM(A1)')]));
    expect(text, contains(",'=SUM(A1),"));
    expect(readFormulaText("'=SUM(A1)"), '=SUM(A1)');
    expect(_csv(_rows([_spent(-100, note: 'a;=1')])), contains("\"a;'=1\""));
    expect(readFormulaText("a;'=1"), 'a;=1');
  });

  test('a header, a mark that Excel needs, and lines that end as it wants', () {
    final bytes = exportedCsv(_rows([_spent(-1230, payee: 'Fournil')]));
    expect(bytes.take(3), [0xef, 0xbb, 0xbf]);
    expect(const LineSplitter().convert(utf8.decode(bytes)), [
      _line('''
date | account | account_currency | type | amount | currency |
original_amount | original_currency | payee | category | subcategory |
note | tags | transfer_account | transfer_amount | transfer_currency | transfer_date |
status | transaction_id | split_index | paid_for | event'''),
      _line('''
2026-03-13 | Compte courant | EUR | expense | 12.30 | EUR |  |  |
Fournil | Alimentation | Pain |  |  |  |  |  |  | pending | one | 0 |  |'''),
    ]);
    expect(utf8.decode(bytes), endsWith('one,0,,\r\n'));
  });

  test('one row for each part, with the same identifier', () {
    final rows = _rows([
      _spent(
        -3000,
        splits: [
          Split(amount: _m(-1800, 'EUR'), categoryId: 'food'),
          Split(amount: _m(-1200, 'EUR'), person: 'Léa'),
        ],
      ),
    ]);
    final lines = const LineSplitter().convert(_csv(rows)).skip(1);
    expect(lines, [
      _line('''
2026-03-13 | Compte courant | EUR | expense | 18.00 | EUR |  |  |  |
Alimentation |  |  |  |  |  |  |  | pending | one | 0 |  |'''),
      _line('''
2026-03-13 | Compte courant | EUR | expense | 12.00 | EUR |  |  |  |  |
 |  |  |  |  |  |  | pending | one | 1 | Léa |'''),
    ]);
  });

  test('a transfer is one row, with what left and what arrived', () {
    final rows = _rows([
      Transfer(
        id: 'two',
        fromId: 'bank',
        toId: 'tunis',
        day: _d(14),
        sent: _m(10000, 'EUR'),
        received: _m(335000, 'TND'),
      ),
    ]);
    expect(
      const LineSplitter().convert(_csv(rows)).last,
      _line('''
2026-03-14 | Compte courant | EUR | transfer | 100.00 | EUR |  |  |  |
 |  |  |  | Compte à Tunis | 335.000 | TND | 2026-03-14 |  | two | 0 |  |'''),
    );
  });

  test('one leg that lost the other still has its row', () {
    final row = _rows([_spent(-1000, splits: const [])]).single;
    expect((row[ExportColumn.amount]! as ExportedAmount).written, '10.00');
    expect((row[ExportColumn.splitIndex]! as ExportedText).text, '0');
  });

  test('what the bank wrote stands for a name nobody gave', () {
    Payment paid({String? payee}) => Payment(
      accountId: 'bank',
      day: _d(13),
      amount: _m(-100, 'EUR'),
      splits: [Split(amount: _m(-100, 'EUR'))],
      payee: payee,
      rawText: 'CB FOURNIL 1303',
    );
    expect(_cell(paid(), ExportColumn.payee), 'CB FOURNIL 1303');
    expect(_cell(paid(payee: 'Fournil'), ExportColumn.payee), 'Fournil');
  });

  test(
    'an opening balance keeps its sign, and one nobody gave is left out',
    () {
      final rows = _rows([], {
        'card': _account('Carte', 'EUR', -50000),
        'cash': _account('Espèces', 'EUR'),
      });
      expect(const LineSplitter().convert(_csv(rows)).skip(1), [
        _line('''
2026-01-01 | Carte | EUR | opening | -500.00 | EUR |  |  |  |  |  |  |
 |  |  |  |  |  |  |  |  |'''),
      ]);
    },
  );

  test('money back is an income in the category of the expense', () {
    final back = _spent(1230);
    expect(_cell(back, ExportColumn.type), 'income');
    expect(_cell(back, ExportColumn.amount), '12.30');
    expect(_cell(back, ExportColumn.subcategory), 'Pain');
  });

  group('a purchase in another currency', () {
    ForeignAmount foreign(FxStatus status) =>
        ForeignAmount(original: _m(-2000, 'USD'), status: status);

    test('has both amounts', () {
      final entry = _spent(-1818, foreign: foreign(FxStatus.realised));
      expect(_cell(entry, ExportColumn.amount), '18.18');
      expect(_cell(entry, ExportColumn.originalAmount), '20.00');
      expect(_cell(entry, ExportColumn.originalCurrency), 'USD');
    });

    test('is an expense while it waits for a rate', () {
      final entry = _spent(0, foreign: foreign(FxStatus.unconverted));
      expect(_cell(entry, ExportColumn.type), 'expense');
      expect(_cell(entry, ExportColumn.amount), '0.00');
      expect(_cell(entry, ExportColumn.originalAmount), '20.00');
    });

    test('has what was typed for each part', () {
      final rows = _rows([
        _spent(
          -1818,
          foreign: foreign(FxStatus.realised),
          splits: [
            Split(amount: _m(-909, 'EUR'), original: _m(-1000, 'USD')),
            Split(amount: _m(-909, 'EUR'), original: _m(-1000, 'USD')),
          ],
        ),
      ]);
      for (final row in rows) {
        final original = row[ExportColumn.originalAmount]! as ExportedAmount;
        expect(original.written, '10.00');
      }
    });
  });

  group('a part of the ledger', () {
    final accounts = {
      'bank': _account('Compte courant', 'EUR', 10000),
      'tunis': _account('Compte à Tunis', 'TND', 5000),
    };
    Payment paid(String id, String accountId, Day day) => Payment(
      id: id,
      accountId: accountId,
      day: day,
      amount: _m(-3000, accountId == 'bank' ? 'EUR' : 'TND'),
      splits: [
        Split(
          amount: _m(-1800, accountId == 'bank' ? 'EUR' : 'TND'),
          categoryId: 'food',
        ),
        Split(
          amount: _m(-1200, accountId == 'bank' ? 'EUR' : 'TND'),
          categoryId: 'bread',
        ),
      ],
    );
    Transfer moved(String id, Day day) => Transfer(
      id: id,
      fromId: 'bank',
      toId: 'tunis',
      day: day,
      sent: _m(10000, 'EUR'),
      received: _m(335000, 'TND'),
    );
    final entries = [
      paid('february', 'bank', _d(28, 2)),
      paid('first', 'bank', _d(1)),
      paid('elsewhere', 'tunis', _d(15)),
      moved('moved', _d(20)),
      paid('last', 'bank', _d(31)),
      paid('april', 'bank', _d(1, 4)),
    ];

    /// The identifiers of the rows, each once for each row.
    List<String> found(ExportScope scope) => [
      for (final row in _rows(entries, accounts, scope))
        switch (row[ExportColumn.transactionId]) {
          ExportedText(:final text) => text,
          _ => 'opening',
        },
    ];

    test('eng_028_v_8', () {
      expect(
        found(ExportScope(from: _d(1), to: _d(31), accountIds: {'bank'})),
        ['first', 'first', 'moved', 'last', 'last'],
      );
    });

    test('of one account has its opening, and what arrived on it', () {
      expect(found(const ExportScope(accountIds: {'tunis'})), [
        'opening', 'elsewhere', 'elsewhere', 'moved', //
      ]);
    });

    test('of one category has the parts of it, by their own number', () {
      final rows = _rows(
        entries,
        accounts,
        const ExportScope(categoryIds: {'bread'}),
      );
      expect(rows, hasLength(5));
      for (final row in rows) {
        expect((row[ExportColumn.amount]! as ExportedAmount).money.minor, 1200);
        expect((row[ExportColumn.splitIndex]! as ExportedText).text, '1');
      }
    });

    test('of no category has the parts without one, and no transfer', () {
      final rows = _rows(
        [
          _spent(-500, splits: [Split(amount: _m(-500, 'EUR'))]),
          ...entries,
        ],
        accounts,
        const ExportScope(categoryIds: {'none', null}),
      );
      expect(rows, hasLength(1));
      expect(rows.single[ExportColumn.category], isNull);
    });

    test('of a day has a transfer that arrived then, for that account', () {
      final late = Transfer(
        id: 'late',
        fromId: 'bank',
        toId: 'tunis',
        day: _d(28, 2),
        arrivalDay: _d(2),
        sent: _m(10000, 'EUR'),
        received: _m(335000, 'TND'),
      );
      int count(String account) => _rows(
        [late],
        accounts,
        ExportScope(from: _d(1), to: _d(31), accountIds: {account}),
      ).length;
      expect(count('tunis'), 1);
      expect(count('bank'), 0);
      expect(_csv(_rows([late])), contains(',TND,2026-03-02,'));
    });

    test('and all of it has everything', () {
      expect(found(const ExportScope()), hasLength(2 + 5 * 2 + 1));
    });
  });

  test('tags stand in one cell', () {
    expect(
      _cell(_spent(-100, tags: {'Été', 'Mer'}), ExportColumn.tags),
      'Été; Mer',
    );
  });

  test('a currency without decimals has no dot', () {
    expect(ExportedAmount(_m(145, 'JPY')).written, '145');
    expect(ExportedAmount(_m(5, 'EUR')).written, '0.05');
    expect(ExportedAmount(_m(-5, 'TND')).written, '-0.005');
  });

  test('no text can be run, and each comes back as it was', () {
    for (final text in ['=1', '+33 6', '-5 %', '@moi', "'=1", "''-1"]) {
      expect(withoutFormula(text), "'$text");
      expect(readFormulaText(withoutFormula(text)), text, reason: text);
    }
    for (final text in ['', 'pain', "'pain", "l'eau", 'a=b', "'", 'a; b']) {
      expect(withoutFormula(text), text);
      expect(readFormulaText(text), text);
    }
  });

  test('nor where a spreadsheet cuts a text, or skips what is before', () {
    for (final (text, written) in [
      ('a;=1', "a;'=1"),
      ('a\t=1', "a\t'=1"),
      ('a\n=1\r\n+2', "a\n'=1\r\n'+2"),
      ('  =1', "  '=1"),
      ('a;"=1"', "a;\"'=1\""),
      ("a;'=1;-2", "a;''=1;'-2"),
      ('\n\n;;@a', "\n\n;;'@a"),
      ('＝1', "'＝1"),
      ('Mer; -5', "Mer; '-5"),
    ]) {
      expect(withoutFormula(text), written);
      expect(readFormulaText(written), text);
    }
    // Quoted, for one that cuts at each semicolon or tab.
    final csv = _csv(_rows([_spent(-100, note: 'a;=1', payee: 'b\tc')]));
    expect(csv, contains(',"a;\'=1",'));
    expect(csv, contains(',"b\tc",'));
  });

  test('an expense says the name of its event', () {
    final amount = Money(-5000, Currency.of('EUR'));
    final [inOne, inNone] = _rows([
      for (final event in const [
        (id: 'e', name: 'Djerba', isOutOfUsual: true),
        null,
      ])
        Payment(
          accountId: 'a',
          day: Day(2026, 12, 20),
          amount: amount,
          splits: [Split(amount: amount)],
          event: event,
        ),
    ]);
    expect((inOne[ExportColumn.event]! as ExportedText).text, 'Djerba');
    expect(inNone[ExportColumn.event], isNull);
  });

  test('what is lent or borrowed says so, and for whom', () {
    Payment loan(int minor) {
      final amount = Money(minor, Currency.of('EUR'));
      return Payment(
        accountId: 'a',
        day: Day(2026, 12, 20),
        amount: amount,
        splits: [Split(amount: amount, categoryId: 'pain', person: 'Ali')],
        rawText: 'VIR',
        isLoan: true,
      );
    }

    String? told(ExportRow row, ExportColumn column) => switch (row[column]) {
      ExportedText(:final text) => text,
      ExportedAmount(:final written) => written,
      _ => null,
    };
    final [given, received] = _rows([loan(-5000), loan(2000)]);
    expect(told(given, .type), 'loan_given');
    expect(told(received, .type), 'loan_received');
    expect(told(given, .amount), '50.00');
    for (final row in [given, received]) {
      expect(told(row, .paidFor), 'Ali');
      // The one that the app gives it is no category of the user.
      expect(told(row, .category), isNull);
      expect(told(row, .subcategory), isNull);
      expect(told(row, .payee), 'VIR');
    }
  });

  test('a space at an end is kept by quotes', () {
    final csv = _csv(_rows([_spent(-100, note: 'pain ', payee: ' ici')]));
    expect(csv, contains(',"pain ",'));
    expect(csv, contains(',"\u0020ici",'));
  });

  test('a long run of empty lines is read once', () {
    final text = '${'\n' * 200000}=1';
    final watch = Stopwatch()..start();
    expect(withoutFormula(text), "${'\n' * 200000}'=1");
    // It took minutes when each line end was a start of its own.
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  test('blanks, quotes and line ends in any order', () {
    final random = Random(28);
    const signs = [
      '\n',
      '\r',
      '\t',
      ';',
      ' ',
      '"',
      "'",
      '=',
      'a',
      '\u00a0',
      ',',
    ];
    // As it was first written, one character at a time.
    String slowly(String text) {
      final to = StringBuffer();
      for (var at = 0; at < text.length; at++) {
        final before = text.substring(0, at);
        final isStart = RegExp(r'(?:^|[;\t\r\n])[\s"]*$').hasMatch(before);
        final isRun = RegExp("^'*=").hasMatch(text.substring(at));
        if (isStart && isRun) to.write("'");
        to.write(text[at]);
      }
      return '$to';
    }

    for (var round = 0; round < 20000; round++) {
      final text = [
        for (var i = random.nextInt(9); i > 0; i--)
          signs[random.nextInt(signs.length)],
      ].join();
      expect(withoutFormula(text), slowly(text), reason: '$round');
      expect(readFormulaText(withoutFormula(text)), text, reason: '$round');
    }
  });
}
