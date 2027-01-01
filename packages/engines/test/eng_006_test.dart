import 'package:engines/engines.dart';
import 'package:test/test.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Money _money(int minor) => Money(minor, _eur);

StatementLine _line(
  String day,
  int minor,
  String label, {
  String? reference,
  Money? original,
  int line = 2,
}) => StatementLine(
  line: line,
  day: Day.parse('2026-$day'),
  amount: _money(minor),
  label: label,
  reference: reference,
  original: original,
);

KnownEntry _entry(
  String id,
  String day,
  int minor, {
  List<String> names = const [],
  String account = 'current',
  String? payeeId,
  String? bookedOn,
  String? hash,
  String? ref,
  Money? original,
  FxStatus fxStatus = FxStatus.none,
  bool isAlone = true,
  bool isDeleted = false,
}) => KnownEntry(
  id: id,
  accountId: account,
  day: Day.parse('2026-$day'),
  amount: _money(minor),
  names: names,
  payeeId: payeeId,
  bookedOn: bookedOn == null ? null : Day.parse('2026-$bookedOn'),
  importHash: hash,
  externalRef: ref,
  original: original,
  fxStatus: fxStatus,
  isAlone: isAlone,
  isDeleted: isDeleted,
);

/// What is said of each line, in one word and the entries it names.
List<String> _judge(
  List<StatementLine> lines,
  List<KnownEntry> known, {
  String? Function(String)? payeeOf,
}) => [
  for (final verdict in guardLines(
    lines,
    accountId: 'current',
    known: known,
    payeeOf: payeeOf,
  ))
    switch (verdict) {
      NewLine(:final peerId, :final isWithdrawal) =>
        'new${peerId == null ? '' : ' with $peerId'}'
            '${isWithdrawal ? ' cash' : ''}',
      KnownLine(:final entry) => 'known ${entry.id}',
      MergeLine(:final entry) => 'merge ${entry.id}',
      AskLine(:final entries) =>
        'ask ${[for (final entry in entries) entry.id].join(' ')}',
    },
];

/// The ledger after [lines] came in as they are.
List<KnownEntry> _imported(List<StatementLine> lines) => [
  for (final (i, verdict) in guardLines(
    lines,
    accountId: 'current',
    known: [],
  ).indexed)
    KnownEntry(
      id: 'i${i + 1}',
      accountId: 'current',
      day: verdict.line.day,
      amount: verdict.line.amount,
      names: [verdict.line.label],
      importHash: verdict.importHash,
      externalRef: verdict.line.reference,
    ),
];

/// The pairs that may be one transfer. "out" is not one with any of [no].
List<String> _propose(List<KnownEntry> known, [List<String> no = const []]) => [
  for (final (:outgoing, :incoming) in proposeTransfers(
    known,
    declined: {for (final id in no) ('out', id)},
  ))
    '${outgoing.id} ${incoming.id}',
];

void main() {
  group('ENG-006 vectors', () {
    test('eng_006_v_7', () {
      final out = _entry('out', '03-03', -20000);
      final came = _entry('in', '03-04', 20000, account: 'savings');
      expect(_propose([out, came]), ['out in']);
      expect(_propose([out, came], ['in']), isEmpty);
      // A third row that fits one of them is.
      final third = _entry('third', '03-06', 20000, account: 'cash');
      expect(_propose([out, came, third], ['in']), ['out third']);
    });

    test('1: a typed purchase is completed by its line', () {
      expect(
        _judge(
          [_line('03-04', -1450, 'CB BOULANGERIE')],
          [
            _entry('typed', '03-03', -1450, names: ['Boulangerie']),
          ],
        ),
        ['merge typed'],
      );
    });

    test('2: two like lines are two, and none the second time', () {
      final lines = [
        _line('03-10', -120, 'CB CAFE 1234 LYON'),
        _line('03-10', -120, 'CB CAFE 5678 LYON', line: 3),
      ];
      expect(_judge(lines, []), ['new', 'new']);
      expect(_judge(lines, _imported(lines)), ['known i1', 'known i2']);
    });

    test('3: an estimate is known by what the merchant charged', () {
      final typed = _entry(
        'hotel',
        '03-03',
        -3000,
        names: ['Hotel Africa'],
        original: Money(-100000, _tnd),
        fxStatus: FxStatus.estimated,
      );
      StatementLine line(Money? original) =>
          _line('03-05', -3055, 'CB HOTEL AFRICA', original: original);
      expect(_judge([line(Money(-100000, _tnd))], [typed]), ['merge hotel']);
      // Another charge there, of nearly as much.
      expect(_judge([line(Money(-101000, _tnd))], [typed]), ['new']);
      // The file does not say what was charged.
      expect(_judge([line(null)], [typed]), ['ask hotel']);
    });

    test('eng_006_v_4', () {
      expect(
        _judge(
          [_line('03-03', -500, 'CB BOULANGERIE')],
          [_entry('a', '03-03', -500), _entry('b', '03-03', -500)],
        ),
        ['ask a b'],
      );
    });

    test('eng_006_v_5', () {
      final savings = _entry('in', '03-04', 20000, account: 'savings');
      expect(_judge([_line('03-03', -20000, 'VIR LIVRET A')], [savings]), [
        'new with in',
      ]);
    });
  });

  test('eng_006_v_6', () {
    KnownEntry hotel(String id, String day) => _entry(
      id,
      day,
      0,
      names: ['Hotel Africa'],
      original: Money(-100000, _tnd),
      fxStatus: FxStatus.unconverted,
    );
    final line = _line(
      '03-05',
      -3055,
      'CB HOTEL AFRICA',
      original: Money(-100000, _tnd),
    );
    expect(_judge([line], [hotel('a', '03-03')]), ['merge a']);
    expect(_judge([line], [hotel('a', '03-03'), hotel('b', '03-04')]), [
      'ask a b',
    ]);
  });

  group('a line that came in before', () {
    test('is known in a file that starts or ends elsewhere', () {
      final march = [
        _line('03-10', -120, 'CB CAFE'),
        _line('03-10', -120, 'CB CAFE'),
        _line('03-11', -500, 'CB LIVRES'),
      ];
      expect(
        _judge([
          ...march.skip(2),
          _line('03-12', -500, 'CB LIVRES'),
        ], _imported(march)),
        ['known i3', 'new'],
      );
      // Taken at noon, then the next day.
      expect(_judge(march, _imported(march.take(1).toList())), [
        'known i1',
        'new',
        'new',
      ]);
    });

    test('never swallows the same purchase of the next day', () {
      final monday = [_line('03-09', -120, 'CB CAFE')];
      expect(_judge([_line('03-10', -120, 'CB CAFE')], _imported(monday)), [
        'new',
      ]);
    });

    test('stays away when the user deleted it', () {
      final lines = [_line('03-10', -120, 'CB CAFE')];
      final hash = _imported(lines).single.importHash;
      expect(
        _judge(lines, [
          _entry('x', '03-10', -120, hash: hash, isDeleted: true),
        ]),
        ['known x'],
      );
    });

    test('is asked about when the bank changed its text', () {
      final before = [_line('03-10', -120, 'CARTE EN COURS')];
      expect(
        _judge([_line('03-10', -120, 'CB CAFE LYON')], _imported(before)),
        ['ask i1'],
      );
      // Booked the next day, as the merge said.
      expect(
        _judge(
          [_line('03-11', -120, 'CB CAFE LYON')],
          [_entry('m', '03-10', -120, bookedOn: '03-11', hash: 'other')],
        ),
        ['ask m'],
      );
    });

    test('is asked about for its own amount and only while it is there', () {
      final line = _line('03-10', -120, 'CB CAFE LYON');
      expect(_judge([line], [_entry('m', '03-10', -121, hash: 'x')]), ['new']);
      expect(
        _judge(
          [line],
          [_entry('m', '03-10', -120, hash: 'x', isDeleted: true)],
        ),
        ['new'],
      );
    });

    test('is one, however different its other account is', () {
      final lines = [_line('03-10', -120, 'CB CAFE')];
      String hash(String account) =>
          guardLines(lines, accountId: account, known: []).single.importHash;
      expect(hash('a'), isNot(hash('b')));
      expect(hash('a'), hash('a'));
    });
  });

  group('a reference of the bank', () {
    test('names the same entry, whatever the day and the text', () {
      final entry = _entry('sms', '03-01', -500, ref: 'R1');
      expect(_judge([_line('03-09', -500, 'PRLV', reference: 'R1')], [entry]), [
        'merge sms',
      ]);
    });

    test('is asked about with another amount, or once a file showed it', () {
      final line = _line('03-09', -500, 'PRLV', reference: 'R1');
      expect(_judge([line], [_entry('sms', '03-01', -450, ref: 'R1')]), [
        'ask sms',
      ]);
      expect(
        _judge([line], [_entry('i', '03-01', -500, ref: 'R1', hash: 'x')]),
        ['ask i'],
      );
      // On the same day it is one entry all the same.
      expect(
        _judge([line], [_entry('i', '03-09', -500, ref: 'R1', hash: 'x')]),
        ['ask i'],
      );
    });

    test('says nothing after 10 days: a debit has the same each month', () {
      final line = _line('03-15', -999, 'PRLV FILMS', reference: 'M1');
      String with_(String day, {String? hash}) => _judge(
        [line],
        [_entry('i', day, -999, ref: 'M1', hash: hash)],
      ).single;
      expect(with_('03-05'), 'merge i');
      expect(with_('03-25'), 'merge i');
      expect(with_('03-04'), 'new');
      expect(with_('03-26'), 'new');
      expect(with_('02-15', hash: 'x'), 'new');
    });

    test('names an entry the user deleted, which stays away', () {
      final line = _line('03-09', -500, 'PRLV', reference: 'R1');
      for (final hash in [null, 'x']) {
        final entry = _entry(
          'sms',
          '03-01',
          -500,
          ref: 'R1',
          hash: hash,
          isDeleted: true,
        );
        expect(_judge([line], [entry]), ['known sms']);
      }
      // With another amount it is not the one the user did not want.
      expect(
        _judge(
          [line],
          [_entry('sms', '03-01', -450, ref: 'R1', isDeleted: true)],
        ),
        ['new'],
      );
    });

    test('is asked about beside what else the line may be', () {
      final line = _line('03-09', -500, 'CB CAFE', reference: 'R1');
      expect(
        _judge(
          [line],
          [
            _entry('sms', '03-05', -450, ref: 'R1'),
            _entry('cafe', '03-09', -500, names: ['Café']),
            _entry('nameless', '03-09', -500),
            _entry('gym', '03-09', -500, names: ['Gym']),
          ],
        ),
        ['ask sms cafe nameless gym'],
      );
    });

    test('does not name the purchase when the money comes back', () {
      final line = _line('03-09', 500, 'AVOIR', reference: 'R1');
      expect(_judge([line], [_entry('sms', '03-05', -500, ref: 'R1')]), [
        'new',
      ]);
      final abroad = _entry(
        'hotel',
        '03-05',
        0,
        ref: 'R1',
        original: Money(-100000, _tnd),
        fxStatus: FxStatus.unconverted,
      );
      expect(_judge([line], [abroad]), ['new']);
      final paid = _line('03-09', -500, 'HOTEL', reference: 'R1');
      expect(_judge([paid], [abroad]), ['ask hotel']);
    });

    test('is not asked about when another line of the file is that entry', () {
      final first = _line('03-08', -450, 'PRLV');
      final entry = _entry(
        'i',
        '03-08',
        -450,
        ref: 'R1',
        hash: importHashOf(first, 'current', 1),
      );
      final other = _line('03-09', -500, 'PRLV', reference: 'R1');
      expect(_judge([first, other], [entry]), ['known i', 'new']);
    });

    test('names nothing when it comes back', () {
      final entry = _entry('sms', '03-01', -500, ref: 'WEB');
      expect(
        _judge(
          [
            _line('03-09', -500, 'PRLV', reference: 'WEB'),
            _line('03-09', -500, 'PRLV', reference: 'WEB'),
          ],
          [entry],
        ),
        ['new', 'new'],
      );
      expect(
        _judge(
          [_line('03-09', -500, 'PRLV', reference: 'WEB')],
          [entry, _entry('other', '03-01', -500, ref: 'WEB')],
        ),
        ['new'],
      );
    });
  });

  group('a typed entry', () {
    KnownEntry bakery(String day, [int minor = -500, String id = 'typed']) =>
        _entry(id, day, minor, names: ['Boulangerie du port']);
    const label = 'CB BOULANGERIE PORT LYON 12/03';

    test('is looked for from 1 day before it to 3 days after', () {
      String on(String day) =>
          _judge([_line(day, -500, label)], [bakery('03-10')]).single;
      expect(on('03-08'), 'new');
      expect(on('03-09'), 'merge typed');
      expect(on('03-13'), 'merge typed');
      expect(on('03-14'), 'new');
    });

    test('has the same amount and sign, in the same account', () {
      expect(_judge([_line('03-10', -501, label)], [bakery('03-10')]), ['new']);
      expect(_judge([_line('03-10', 500, label)], [bakery('03-10')]), ['new']);
      expect(
        _judge(
          [_line('03-10', -500, label)],
          [
            _entry(
              'x',
              '03-10',
              -500,
              names: ['Boulangerie'],
              account: 'other',
            ),
          ],
        ),
        ['new'],
      );
    });

    test('is asked about without a name, or with another', () {
      for (final names in [
        <String>[],
        ['Boulangerie de la gare'],
        ['Lyon Part-Dieu'],
      ]) {
        expect(
          _judge(
            [_line('03-10', -500, label)],
            [_entry('x', '03-10', -500, names: names)],
          ),
          ['ask x'],
          reason: '$names',
        );
      }
    });

    test('is asked about when the text of the bank names no shop', () {
      for (final (name, text) in [
        ('Café', 'CB 1234'),
        ('Virement', 'VIREMENT LOYER'),
        ('Carte', 'PAIEMENT CARTE SEPA'),
      ]) {
        expect(
          _judge(
            [_line('03-10', -500, text)],
            [
              _entry('x', '03-10', -500, names: [name]),
            ],
          ),
          ['ask x'],
          reason: name,
        );
      }
    });

    test('is known by the payee its text stands for', () {
      expect(
        _judge(
          [_line('03-10', -500, 'SARL DUPONT')],
          [
            _entry('x', '03-10', -500, names: ['Chez Léa'], payeeId: 'lea'),
          ],
          payeeOf: (label) => label == 'SARL DUPONT' ? 'lea' : null,
        ),
        ['merge x'],
      );
    });

    test('wins over one of another shop, not over one without a name', () {
      final other = _entry('gym', '03-10', -500, names: ['Salle de sport']);
      expect(_judge([_line('03-10', -500, label)], [bakery('03-10'), other]), [
        'merge typed',
      ]);
      expect(
        _judge(
          [_line('03-10', -500, label)],
          [bakery('03-10'), _entry('x', '03-10', -500)],
        ),
        ['ask typed x'],
      );
    });

    test('completes one line only, the nearest', () {
      expect(
        _judge(
          [_line('03-13', -500, label), _line('03-10', -500, label)],
          [bakery('03-10')],
        ),
        ['new', 'merge typed'],
      );
    });

    test('is found for each of many lines', () {
      expect(
        _judge(
          [_line('03-10', -500, label), _line('03-16', -500, label)],
          [bakery('03-10', -500, 'a'), bakery('03-15', -500, 'b')],
        ),
        ['merge a', 'merge b'],
      );
    });

    test('that was deleted before any file is forgotten', () {
      expect(
        _judge(
          [_line('03-10', -500, label)],
          [
            _entry('x', '03-10', -500, names: ['Boulangerie'], isDeleted: true),
          ],
        ),
        ['new'],
      );
    });
  });

  group('an open purchase in another currency', () {
    KnownEntry hotel(FxStatus status, int minor) => _entry(
      'hotel',
      '03-03',
      minor,
      names: ['Hotel Africa'],
      original: Money(-100000, _tnd),
      fxStatus: status,
    );
    String of(KnownEntry entry, int minor, {Money? original}) => _judge(
      [_line('03-04', minor, 'CB HOTEL AFRICA', original: original)],
      [entry],
    ).single;

    test('is asked about up to a tenth from its estimate', () {
      expect(of(hotel(FxStatus.estimated, -3000), -3300), 'ask hotel');
      expect(of(hotel(FxStatus.estimated, -3000), -2700), 'ask hotel');
      expect(of(hotel(FxStatus.estimated, -3000), -3301), 'new');
      expect(of(hotel(FxStatus.estimated, -3000), 3000), 'new');
    });

    test('is not asked about for the line of another shop', () {
      String shop(KnownEntry entry, int minor) =>
          _judge([_line('03-05', minor, 'CB CARREFOUR LYON')], [entry]).single;
      expect(shop(hotel(FxStatus.unconverted, 0), -4210), 'new');
      expect(shop(hotel(FxStatus.estimated, -3000), -3090), 'new');
      // The same amount to the cent may be it.
      expect(
        shop(_entry('x', '03-03', -4210, names: ['Hotel Africa']), -4210),
        'ask x',
      );
      // A purchase without a name is no reason to ask of every line.
      expect(
        shop(
          _entry(
            'x',
            '03-03',
            0,
            original: Money(-100000, _tnd),
            fxStatus: FxStatus.unconverted,
          ),
          -4210,
        ),
        'new',
      );
    });

    test('is not hidden by a currency that is only a word', () {
      final estimate = hotel(FxStatus.estimated, -3000);
      expect(
        of(estimate, -3100, original: Money(-200, Currency.of('CAD'))),
        'ask hotel',
      );
    });

    test('does not hide one of another name with the very amount', () {
      final known = [
        _entry(
          'abroad',
          '03-01',
          0,
          names: ['CAFE'],
          original: Money(-500, Currency.of('JPY')),
          fxStatus: FxStatus.unconverted,
        ),
        _entry('typed', '03-02', -1200, names: ['Lunch']),
      ];
      expect(_judge([_line('03-03', -1200, 'CAFE')], known), [
        'ask abroad typed',
      ]);
    });
    test('is asked about while it waits for a rate', () {
      final waiting = hotel(FxStatus.unconverted, 0);
      expect(of(waiting, -9999), 'ask hotel');
      expect(of(waiting, 9999), 'new');
      expect(of(waiting, -9999, original: Money(-100000, _tnd)), 'merge hotel');
      expect(of(waiting, 9999, original: Money(100000, _tnd)), 'new');
      expect(of(waiting, -9999, original: Money(-100001, _tnd)), 'new');
      // What was charged is the same to the cent, whatever the name.
      for (final names in [
        <String>[],
        ['Vacances'],
      ]) {
        for (final status in [FxStatus.unconverted, FxStatus.estimated]) {
          final other = _entry(
            'hotel',
            '03-03',
            status == FxStatus.unconverted ? 0 : -3000,
            names: names,
            original: Money(-100000, _tnd),
            fxStatus: status,
          );
          expect(
            of(other, -9999, original: Money(-100000, _tnd)),
            'ask hotel',
            reason: '$names $status',
          );
        }
      }
      final estimate = hotel(FxStatus.estimated, -3000);
      expect(
        of(estimate, -9999, original: Money(-100000, _tnd)),
        'merge hotel',
      );
    });

    test('keeps the amount the bank gave once it is known', () {
      final done = hotel(FxStatus.realised, -3055);
      expect(of(done, -3055), 'merge hotel');
      expect(of(done, -3000, original: Money(-100000, _tnd)), 'new');
    });
  });

  test('an amount that is fixed takes no other', () {
    KnownEntry entry({required bool isFixed}) => KnownEntry(
      id: 'x',
      accountId: 'current',
      day: Day.parse('2026-03-10'),
      amount: _money(-500),
      isFixed: isFixed,
    );
    final (same, other) = (
      _line('03-10', -500, 'X'),
      _line('03-10', -501, 'X'),
    );
    expect(entry(isFixed: true).canTake(same), isTrue);
    expect(entry(isFixed: true).canTake(other), isFalse);
    expect(entry(isFixed: false).canTake(other), isTrue);
  });

  test('the hashes of a file are the ones of its verdicts', () {
    final lines = [
      _line('03-10', -120, 'CB CAFE'),
      _line('03-10', -120, 'CB CAFE 10/03'),
      _line('03-11', -120, 'CB CAFE'),
    ];
    final hashes = importHashesOf(lines, 'current');
    expect(hashes, [
      for (final verdict in guardLines(lines, accountId: 'current', known: []))
        verdict.importHash,
    ]);
    expect(hashes.toSet(), hasLength(3));
  });

  test('one side of a transfer and a fee are entries like others', () {
    for (final id in ['leg', 'fee']) {
      final entry = _entry(id, '03-10', -20000, isAlone: false);
      expect(_judge([_line('03-10', -20000, 'VIR LIVRET')], [entry]), [
        'ask $id',
      ]);
      expect(_judge([_line('03-10', -100, 'FRAIS')], [entry]), ['new']);
    }
  });

  group('two accounts of the user', () {
    test('need opposite amounts, within 3 days, and a free entry', () {
      String with_(KnownEntry entry) =>
          _judge([_line('03-10', -20000, 'VIR')], [entry]).single;
      KnownEntry side(String day, int minor, {bool isAlone = true}) =>
          _entry('in', day, minor, account: 'savings', isAlone: isAlone);
      expect(with_(side('03-13', 20000)), 'new with in');
      expect(with_(side('03-07', 20000)), 'new with in');
      expect(with_(side('03-14', 20000)), 'new');
      expect(with_(side('03-06', 20000)), 'new');
      expect(with_(side('03-10', -20000)), 'new');
      expect(with_(side('03-10', 20000, isAlone: false)), 'new');
      expect(
        with_(_entry('in', '03-10', 20000, account: 's', isDeleted: true)),
        'new',
      );
    });

    test('share one entry with one line', () {
      expect(
        _judge(
          [_line('03-10', -20000, 'VIR'), _line('03-10', -20000, 'VIR')],
          [_entry('in', '03-10', 20000, account: 'savings')],
        ),
        ['new with in', 'new'],
      );
    });
  });

  test('money from a machine is a transfer to cash', () {
    for (final label in [
      'RETRAIT DAB 12/03 LYON',
      'RETRAIT GAB TUNIS',
      "RETRAIT D'ESPÈCES",
      'ATM WITHDRAWAL',
    ]) {
      expect(_judge([_line('03-10', -5000, label)], []), ['new cash']);
      expect(_judge([_line('03-10', 5000, label)], []), ['new']);
    }
    expect(_judge([_line('03-10', -5000, 'CB DABOUL')], []), ['new']);
  });

  group('of two entries that are there, one transfer', () {
    KnownEntry out(String day, {String id = 'out', int minor = -20000}) =>
        _entry(id, day, minor);
    KnownEntry came(String day, {String id = 'in', int minor = 20000}) =>
        _entry(id, day, minor, account: 'savings');

    test('is of two accounts and of the same money, 3 days apart', () {
      expect(_propose([out('03-04'), came('03-01')]), ['out in']);
      expect(_propose([came('03-07'), out('03-04')]), ['out in']);
      expect(_propose([out('03-04'), came('03-08')]), isEmpty);
      expect(_propose([out('03-05'), came('03-01')]), isEmpty);
      expect(_propose([out('03-04'), came('03-04', minor: 20001)]), isEmpty);
      expect(_propose([out('03-04'), came('03-04', minor: -20000)]), isEmpty);
      expect(_propose([out('03-04'), _entry('in', '03-04', 20000)]), isEmpty);
      expect(
        _propose([
          out('03-04'),
          KnownEntry(
            id: 'in',
            accountId: 'savings',
            day: Day.parse('2026-03-04'),
            amount: Money(20000, _tnd),
          ),
        ]),
        isEmpty,
      );
    });

    test('is of two that lose nothing by it, and are there', () {
      for (final entry in [
        _entry('in', '03-04', 20000, account: 'savings', isAlone: false),
        _entry('in', '03-04', 20000, account: 'savings', isDeleted: true),
      ]) {
        expect(_propose([out('03-04'), entry]), isEmpty);
      }
      expect(
        _propose([
          _entry('out', '03-04', -20000, isAlone: false),
          came('03-04'),
        ]),
        isEmpty,
      );
    });

    test('takes the nearest, and each entry once', () {
      expect(
        _propose([
          out('03-04'),
          came('03-01', id: 'far'),
          came('03-05', id: 'near'),
        ]),
        ['out near'],
      );
      expect(
        _propose([
          out('03-01', id: 'first'),
          out('03-02', id: 'second'),
          came('03-02', id: 'a'),
          came('03-04', id: 'b'),
        ]),
        // The newest first.
        ['second a', 'first b'],
      );
    });

    test('says the same whatever the order they come in', () {
      final known = [
        out('03-04', id: 'o1'),
        out('03-04', id: 'o2'),
        came('03-04', id: 'i1'),
        came('03-04', id: 'i2'),
      ];
      expect(_propose(known), _propose(known.reversed.toList()));
      expect(_propose(known), hasLength(2));
    });
  });

  test('ENG-005 rule 1: the text of a bank without what changes', () {
    for (final (raw, clean) in [
      ('CB CARREFOUR 1234 PARIS 12/03', 'CARREFOUR PARIS'),
      ('Paiement par carte X4021 Café de  Flore 12/03/26', 'CAFE DE FLORE'),
      ('CARTE 12.03.2026 PAUL 47', 'PAUL 47'),
      ('PRLV SEPA EDF REF000123456', 'PRLV SEPA EDF'),
      ('CBD SHOP', 'CBD SHOP'),
    ]) {
      expect(cleanLabel(raw), clean);
    }
  });

  test('what was charged is read in the text of the bank', () {
    Money? of(String label) => originalIn(label, account: _eur, country: 'FR');
    expect(of('CARTE 12/03 HOTEL TUNIS 1 100,500 TND'), Money(1100500, _tnd));
    expect(of('AMZN 12.50 USD COURS 1,08'), Money(1250, Currency.of('USD')));
    expect(of('CARREFOUR 12,50 EUR'), isNull);
    // 100 dinars and a half, or a hundred thousand: then it is asked about.
    expect(of('HOTEL TUNIS 100,500 TND'), isNull);
    expect(of('12 RUE DE LYON'), isNull);
  });

  test('ten thousand lines are judged in no time', () {
    final lines = [
      for (var i = 0; i < 10000; i++)
        _line('03-${10 + i % 20}', -(100 + i % 700), 'CB SHOP ${i % 300} LYON'),
    ];
    final known = [
      ..._imported(lines.take(5000).toList()),
      for (var i = 0; i < 5000; i++)
        _entry('t$i', '03-${10 + i % 20}', -(100 + i % 700), names: ['Shop']),
    ];
    final watch = Stopwatch()..start();
    expect(_judge(lines, known), hasLength(10000));
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });
}
