import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/categoriser.dart';
import 'package:store/src/repositories/repayment_repository.dart';
import 'package:store/store.dart';
import 'package:test/test.dart';

import 'ledger.dart';
import 'whole.dart';

/// A history made at random is played on the store and on a naive ledger, a
/// plain list of movements that shares nothing with the code of the app. Every
/// balance, category and estimate must agree at every step.
///
/// Rates come late, out of order and corrected, as they do.
const _operations = 300;

/// How many kinds of things a history can meet: what is done, what becomes of
/// it, what is said of repayments, what becomes of a limit, what the user
/// makes of two entries that may be one transfer, what becomes of a name, what
/// is lent, what becomes of an event, what another app brought, and what the
/// check of the month wrote.
const int _kinds = 17 + 29 + 8 + 10 + 7 + 1 + 5 + 4 + 7 + 8 + 4 + 6;

/// The first meets the undo of the first of two imports on one entry, the
/// second a table corrected after it was carried to another day, and the third
/// an expense for somebody whose transfer is turned round, then two entries
/// again. A new kind of operation gives every seed another history: look for
/// those again, by taking `_handOver` out of the imports, `_correct` out of the
/// rate repository, and `_forNobody` out of `joining.dart`.
/// Try a hundred others then, too: three had passed while one in eight of the
/// others found something, in the naive ledger or in the real one.
/// An exchange that is two payments again was met by none of a hundred: a test
/// of `health_test.dart` holds the end of its conversion.
const _seeds = [32, 27, 87];

/// Money that comes or goes on a day.
class Move {
  new(this.account, this.day, this.minor);
  String account;
  int day;
  int minor;

  /// What a fee in another currency was, in its own.
  String? code;
  int? typed;

  /// Its amount is the one of the bank, and no rate moves it.
  bool realised = false;

  /// A statement confirmed it.
  bool held = false;

  bool get follows => typed != null && !realised;
}

/// A row of an entry, as a statement sees it.
typedef Row = ({
  String id,
  int day,
  int minor,
  bool held,
  bool isWaiting,
  bool isGuess,
  void Function() confirm,
});

/// A trip, a party or a move.
class Happening {
  new(this.id, this.name, this.code, {required this.isOut});
  String id;
  String name;
  String code;

  /// What is in it is not usual.
  bool isOut;
  bool deleted = false;
}

class Model {
  new(this.id, this.kind);
  String id;
  String kind; // pay | move
  late String account;
  late int day;
  late int minor;
  List<(String?, int)> splits = [];
  // foreign
  List<int> typed = [];
  String? originalCode;
  int? originalMinor;
  bool realised = false;
  // transfer
  String? to;
  int? arrivalDay;
  int? received;
  Map<String, Move> fees = {};
  bool deleted = false;

  /// Its import was undone: nobody can bring it back.
  bool isForgotten = false;
  // which of its rows a statement confirmed
  bool heldOut = false;
  bool heldIn = false;
  // what it is found by
  String? note;
  String? payee;
  Set<String> tags = {};
  // the line of a file it came from or was completed by, while it is kept
  StatementLine? line;

  /// What another account gave of it, in the same currency.
  Move? cover;

  /// What its own account paid.
  int get own => minor - (cover?.minor ?? 0);
  // expected back, and what the user said it repays
  bool isExpected = false;
  Model? repays;
  // it was lent, borrowed or given back
  bool isLoan = false;
  // the user calls it occasional
  bool isOccasional = false;
  // what it was for, which may be deleted
  Happening? event;
  // what a count of the cash found missing, or too much
  bool isFromCount = false;

  /// What nobody could explain on a statement.
  bool isUnexplained = false;
  // two payments that an import, or the user, made one transfer of
  Twin? twin;

  /// The last day to use what arrived.
  Day? until;

  /// The category that the app gave it when a file brought it.
  String? guess;

  /// How often the user saved it.
  int edits = 0;

  /// Which way the money went, though its amount waits for a rate.
  int get sign => (minor == 0 ? originalMinor ?? 0 : minor).sign;

  /// Neither spent nor earned.
  bool get isAside => isLoan || isUnexplained;

  /// Money that came in, or left, and is still there.
  bool get isIncoming => !deleted && kind == 'pay' && !isAside && sign > 0;
  bool get isOutgoing => !deleted && kind == 'pay' && !isAside && sign < 0;

  /// The event it is in, as long as it is there.
  Happening? get isIn => isOutgoing && !(event?.deleted ?? true) ? event : null;

  /// No usual expense: the user said so, or its event does.
  bool get isApart => isOccasional || (isIn?.isOut ?? false);

  Iterable<Move> moves() sync* {
    if (deleted) return;
    if (kind == 'pay') {
      yield Move(account, day, own)..held = heldOut;
      if (cover case final cover?) yield cover;
    } else {
      yield Move(account, day, -minor)..held = heldOut;
      yield Move(to!, arrivalDay ?? day, received!)..held = heldIn;
    }
    yield* fees.values;
  }
}

/// A payment that is one side of a transfer since a file showed the other side.
class Twin {
  new(
    this.row,
    this.other,
    this.file,
    this.line,
    this.splits, {
    required this.words,
  });

  /// The row of the payment, and the one that the file brought, or the other
  /// one that the user meant: then there is no file. [words] has the notes and
  /// the tags: of the two, and what became of them.
  final String row;
  final Model other;
  final String file;

  /// What each carries of a file, while it stays on its account.
  StatementLine? line;
  List<(String?, int)> splits;
  final ({Words own, Words other, Words both}) words;
}

typedef Words = ({String? note, Set<String> tags});

/// What the bank wrote, as the app knows it again.
String _written(StatementLine line) =>
    '${line.day} ${line.amount.minor} ${line.label}';

bool _same(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// What a line of a file did to a row, and the row as it was.
class Shown {
  new(this.line, this.m, {this.fee, this.isCreated = false})
    : row = fee ?? m.twin?.row ?? m.id;
  final StatementLine line;

  /// Of the transfer, while its row is one side of one.
  Model m;

  /// Null when it is the entry itself.
  final String? fee;
  final bool isCreated;

  /// A transfer that is turned round takes the name of its other row.
  final String row;
  late bool wasHeld;

  /// The line that the row had from an earlier file, and its text.
  StatementLine? earlier;
  String? earlierText;
  late Object former;
  late Object written;
  late int minor;
  late bool realised;
  late List<(String?, int)> splits;
  late List<(String?, int)> after;

  Move? get _fee => m.fees[fee];
  bool get isGone => fee != null && _fee == null;
  bool get isHeld => switch (_fee) {
    final fee? => fee.held,
    null => m.id == row ? m.heldOut : m.heldIn,
  };

  /// The money of the row: a rate or the user changes it, a note does not.
  Object get money => fee == null
      ? (m.minor, m.realised, m.originalCode, m.originalMinor)
      : (_fee!.minor, _fee!.realised, _fee!.code, _fee!.typed);
}

/// What a line of the budget has for one week.
class _Week {
  const new({this.minor, this.basis = .accountAmount, this.carry = .none});
  final int? minor;
  final CountBasis basis;
  final CarryOver carry;

  _Week having({int? Function()? minor, CountBasis? basis, CarryOver? carry}) =>
      _Week(
        minor: minor == null ? this.minor : minor(),
        basis: basis ?? this.basis,
        carry: carry ?? this.carry,
      );
}

/// One line of an account, as a search sees it.
typedef Line = ({
  String id,
  Move move,
  String text,
  Set<String> tags,
  List<(String?, int)> splits,
  List<String?> whom,
  ({String code, int minor, bool realised})? foreign,
  String? giver,
  bool isLoan,
  bool isUnexplained,
});

BigInt roundEven(BigInt number, BigInt d) {
  // By hand: floor, then look at the rest.
  final neg = number < BigInt.zero;
  final n = number.abs();
  var q = n ~/ d;
  final r = n.remainder(d);
  final c = (r + r).compareTo(d);
  if (c > 0 || (c == 0 && q.isOdd)) q += BigInt.one;
  return neg ? -q : q;
}

const exps = {'EUR': 2, 'TND': 3, 'USD': 2, 'JPY': 0, 'GBP': 2};

/// Tables: provider base quote -> day -> rate in millionths.
class Tables {
  final Map<String, Map<int, int>> of = {};

  /// Typed by the user: a pair in alphabetical order -> day -> (base, rate).
  final Map<String, Map<int, (String, int)>> user = {};

  static String pair(String a, String b) => ([a, b]..sort()).join();

  (BigInt, BigInt)? _typed(String a, String b, int day) {
    final t = user[pair(a, b)] ?? {};
    final days = t.keys.where((d) => d <= day).toList()..sort();
    if (days.isEmpty) return null;
    final (base, value) = t[days.last]!;
    final (v, m) = (BigInt.from(value), BigInt.from(1000000));
    return base == a ? (v, m) : (m, v);
  }

  (BigInt, BigInt)? _direct(String a, String b, int day, String key, bool fwd) {
    final t = of[key];
    if (t == null) return null;
    final days = t.keys.where((d) => d <= day).toList()..sort();
    if (days.isEmpty) return null;
    final v = BigInt.from(t[days.last]!);
    final m = BigInt.from(1000000);
    return fwd ? (v, m) : (m, v);
  }

  /// The table that says a and b directly, and whether it reads a>b.
  static (String, bool)? _table(String a, String b) {
    if (a == 'TND' || b == 'TND') {
      return ('${a == 'TND' ? b : a}>TND', b == 'TND');
    }
    if (a == 'EUR') return ('EUR>$b', true);
    if (b == 'EUR') return ('EUR>$a', false);
    return null;
  }

  (BigInt, BigInt)? _cross(String a, String b, String via, int day) {
    final (ka, fa) = _table(a, via)!;
    final (kb, fb) = _table(via, b)!;
    final (ta, tb) = (of[ka] ?? {}, of[kb] ?? {});
    final both = ta.keys.where((d) => d <= day && tb.containsKey(d)).toList()
      ..sort();
    if (both.isEmpty) return null;
    final m = BigInt.from(1000000);
    final (va, vb) = (BigInt.from(ta[both.last]!), BigInt.from(tb[both.last]!));
    return ((fa ? va : m) * (fb ? vb : m), (fa ? m : va) * (fb ? m : vb));
  }

  /// Units of b for one a, as a fraction.
  (BigInt, BigInt)? rate(String a, String b, int day) {
    if (_table(a, b) case (final key, final fwd)) {
      final own = _direct(a, b, day, key, fwd);
      if (own != null) return own;
    }
    for (final via in ['EUR', 'TND']) {
      if (a == via || b == via) continue;
      final found = _cross(a, b, via, day);
      if (found != null) return found;
    }
    return _typed(a, b, day);
  }

  int? convert(int minor, String a, String b, int day) {
    final r = rate(a, b, day);
    if (r == null) return null;
    return roundEven(
      BigInt.from(minor) * r.$1 * BigInt.from(10).pow(exps[b]!),
      r.$2 * BigInt.from(10).pow(exps[a]!),
    ).toInt();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final met = <String, int>{};
  for (final seed in _seeds) {
    test('a random history gives what a naive ledger gives ($seed)', () async {
      for (final MapEntry(key: kind, value: times) in (await replay(
        seed,
      )).entries) {
        met[kind] = (met[kind] ?? 0) + times;
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  // Without one of these they prove less than they say. Run with the others:
  // it only adds up what they met.
  test('between them, the histories meet every kind of thing', () {
    expect(met, hasLength(_kinds), reason: '$met');
    expect(met.values, everyElement(isPositive), reason: '$met');
  });
}

/// Gives how often each kind of thing was met.
Future<Map<String, int>> replay(int seed) async {
  final r = Random(seed);
  // Of its own, so that the marks and the repayments leave every other history
  // as it was.
  final s = Random(1000 + seed);
  final t = Random(2000 + seed);
  final u = Random(3000 + seed);
  final w = Random(4000 + seed);
  final v = Random(5000 + seed);
  final y = Random(6000 + seed);
  final z = Random(7000 + seed);
  final q = Random(8000 + seed);
  final p = Random(9000 + seed);
  final c = Random(11000 + seed);
  final e = Random(12000 + seed);
  final n = Random(13000 + seed);
  final o = Random(14000 + seed);
  final g = Random(15000 + seed);
  final h = Random(16000 + seed);
  final k = Random(17000 + seed);
  final met = {
    'new': 0,
    'merge': 0,
    'ask': 0,
    'known': 0,
    'cash': 0,
    'twice': 0,
    'join': 0,
    'part': 0,
    'both': 0,
    // what happened to two rows between the file that joined them and the undo
    'turned': 0,
    'confirmed': 0,
    'gone': 0,
    // a category that the app found by itself
    'words': 0,
    'learned': 0,
    'usual': 0,
    'starter': 0,
    // what the user said of them
    'agreed': 0,
    'agreed in a form': 0,
    'corrected': 0,
    'always': 0,
    'filled': 0,
    'taken back': 0,
    // what a count held already
    'held': 0,
    'held whole': 0,
    'not held': 0,
    'let go': 0,
    // what the form said of a limit
    'said': 0,
    'crossed': 0,
    // what the user said of two entries that may be one transfer
    'one transfer': 0,
    'one, and undone': 0,
    'two again': 0,
    'two again, and undone': 0,
    'not one': 0,
    'told apart': 0,
    'not one, and undone': 0,
    'one, with two notes': 0,
    // what a search said came back
    'told back': 0,
    // what another account paid of a purchase
    'covered': 0,
    'covered otherwise': 0,
    'covered no more': 0,
    'covered, and confirmed': 0,
    'covered, and released': 0,
    // what became of whom an expense was for
    'name changed': 0,
    'names joined': 0,
    'name removed': 0,
    'told for one': 0,
    // what was lent or borrowed
    'lent': 0,
    'lent all along': 0,
    'no loan': 0,
    'lent no more': 0,
    'owed before': 0,
    'settled': 0,
    'name in loans': 0,
    // what became of an event
    'event': 0,
    'event changed': 0,
    'event deleted': 0,
    'event back': 0,
    'put in an event': 0,
    'in no event': 0,
    'bought for an event': 0,
    'cost of an event': 0,
    // what a history of another app found here, and gave back
    'moved in': 0,
    'here and there': 0,
    'started clean': 0,
    'later than a file': 0,
    // what the check of the month wrote, and took back
    'the same': 0,
    'the same, and undone': 0,
    'a difference': 0,
    'a difference, and undone': 0,
    'a difference refused': 0,
    'held by a statement': 0,
  };
  var db = StoreDatabase(memory());
  addTearDown(() => db.close());
  var store = Store(db);
  await store.identity.createOwner(owner, changeAt(0));
  Day d(int n) => Day(2026, 12, n);
  final codes = <String, String>{}; // account -> currency
  final opening = <String, int>{};
  // The day the opening balance is of, null when nobody gave it.
  final since = <String, int?>{};
  // The last statement of each account: its day and its balance.
  final statements = <String, (int, int)>{};
  for (final code in ['EUR', 'EUR', 'TND', 'TND', 'USD', 'JPY']) {
    final from = r.nextInt(5) == 0 ? null : 1 + r.nextInt(9);
    final o = from == null ? 0 : r.nextInt(200000) - 50000;
    final id = await store.accounts.save(
      Account(
        name: 'a${codes.length}',
        // Every other one is a drawer or a purse, and is counted.
        type: codes.length.isOdd ? AccountType.cash : AccountType.current,
        country: 'FR',
        opening: Money(o, Currency.of(code)),
        openingDay: d(from ?? 9),
        isOpeningKnown: from != null,
      ),
      changeAt(0),
    );
    codes[id] = code;
    opening[id] = o;
    since[id] = from;
  }
  final accounts = codes.keys.toList();
  // For whom each part of a row is, by its name, while the row has one; and
  // the names that were said. A row keeps them while it is one side of a
  // transfer.
  final whom = <String, List<String?>>{};
  final people = <String>{};
  List<String?> forWhom(Model m) =>
      whom[m.id] ?? List.filled(m.splits.length, null);
  final happenings = <Happening>[];
  InEvent? inEntry(Happening? of) => of == null || of.deleted
      ? null
      : (id: of.id, name: of.name, isOutOfUsual: of.isOut);
  final cash = [
    for (final (i, id) in accounts.indexed)
      if (i.isOdd) id,
  ];
  // What was in each the last time it was counted: the one written last, even
  // where the clock was put back.
  final counted = <String, (int, int)>{};
  final categories = [
    for (final row
        in await db
            .customSelect(
              'SELECT id FROM category WHERE system_key IS NULL AND kind = '
              "'expense' LIMIT 8",
            )
            .get())
      row.read<String>('id'),
  ];
  final feeCategory =
      (await db
              .customSelect(
                "SELECT id FROM category WHERE system_key = 'fx_and_fees'",
              )
              .getSingle())
          .read<String>('id');
  final untracked =
      (await db
              .customSelect(
                "SELECT id FROM category WHERE system_key = 'untracked_cash'",
              )
              .getSingle())
          .read<String>('id');
  // What the list of the app says of one of the labels.
  final energy =
      (await db
              .customSelect(
                "SELECT id FROM category WHERE seed_key = 'housing.energy'",
              )
              .getSingle())
          .read<String>('id');
  expect(categories, contains(energy));
  // How a note is written, and how it is looked for.
  const notes = [null, 'Café du port', 'PAIN  et café', 'l’œuf'];
  const looked = {
    'café': 'caf',
    'pain et': 'pain et',
    'oeuf': 'œuf',
    'p3': 'p3',
  };
  // What a loan is in, and what was said of a name besides the entries: below
  // zero the user owes it.
  final lending =
      (await db
              .customSelect(
                "SELECT id FROM category WHERE system_key = 'transfer'",
              )
              .getSingle())
          .read<String>('id');
  final owing = <({String name, String code, int minor})>[];
  final parentOf = {
    for (final row
        in await db
            .customSelect('SELECT id, parent_id AS p FROM category')
            .get())
      row.read<String>('id'): row.readNullable<String>('p'),
  };
  // What an entry without a category is in.
  final none =
      (await db
              .customSelect(
                "SELECT id FROM category WHERE system_key = 'uncategorised'",
              )
              .getSingle())
          .read<String>('id');
  // What a bank wrote of each row, and the rows whose category nobody chose.
  final texts = <String, String?>{};
  final guessed = <String>{};
  // Those that the user agreed to, and when.
  final agreed = <String, int>{};
  // The usual category of a payee, and the ones the user said no to.
  final usual = <String, String>{};
  final declined = <(String, String)>{};

  /// The user chose some of the categories, their payee gave the others.
  bool isChosen(String? id) => id != null && categories.indexOf(id) % 3 != 2;

  final tables = Tables();
  final all = <Model>[];
  var minute = 1;
  final log = <String>[];

  /// What the opening balance of [account] holds already.
  bool isOpenedWith(String account, int day) => day < (since[account] ?? 0);
  // How many searches found something, and how many nothing.
  final looks = {true: 0, false: 0};
  T pick<T>(List<T> list) => list[r.nextInt(list.length)];
  Money money(int minor, String code) => Money(minor, Currency.of(code));

  /// Random parts of [total], by hand.
  List<int> parts(int total, int n) {
    if (n == 1) return [total];
    final sign = total < 0 ? -1 : 1;
    var left = total.abs();
    final out = <int>[];
    for (var i = 0; i < n - 1; i++) {
      final p = left == 0 ? 0 : r.nextInt(left + 1);
      out.add(sign * p);
      left -= p;
    }
    return out..add(sign * left);
  }

  List<Fee> someFees(Model? before) => [
    if (before != null)
      for (final MapEntry(key: id, value: move) in before.fees.entries)
        if (r.nextInt(4) != 0)
          () {
            final keep = move.minor == 0 || r.nextBool();
            final a = keep ? move.account : pick(accounts);
            return Fee(
              id: id,
              accountId: a,
              amount: money(keep ? -move.minor : 1 + r.nextInt(900), codes[a]!),
              read: money(-move.minor, codes[move.account]!),
            );
          }(),
    for (var i = r.nextInt(3); i > 1; i--)
      () {
        final a = pick(accounts);
        return Fee(accountId: a, amount: money(1 + r.nextInt(900), codes[a]!));
      }(),
  ];

  /// Whether a row that was [held] still is, once it holds [now] on [day].
  bool stays(
    bool held,
    String was,
    int minor,
    String account,
    int now,
    int day,
  ) => held && was == account && minor == now && day <= statements[account]!.$1;

  bool isHeld(Model? m) => m != null && m.moves().any((move) => move.held);

  /// A change of what a statement confirmed is refused until it is agreed to.
  Future<void> refused(bool isHeld, Future<void> Function() change) async {
    if (isHeld) {
      await expectLater(change(), throwsA(isA<EntryReconciled>()));
    }
  }

  /// What [fee] comes to on [day], when it is in another currency.
  int worth(Move fee, int day) =>
      tables.convert(fee.typed!, fee.code!, codes[fee.account]!, day) ?? 0;

  Future<void> readFees(Model m, List<Fee> asked) async {
    final old = m.fees;
    m.fees = {};
    final left = <Fee>[];
    for (final fee in asked) {
      final before = old[fee.id];
      if (before == null ||
          !before.follows ||
          before.account != fee.accountId ||
          before.minor != -fee.amount.minor) {
        left.add(fee);
      } else {
        // Not typed again: it is still what it was in its own currency.
        m.fees[fee.id!] = before;
      }
    }
    for (final fee in m.fees.values) {
      fee
        ..day = m.day
        ..minor = worth(fee, m.day);
    }
    final read = (await store.entries.read(m.id))!;
    for (final MapEntry(key: id, value: fee) in m.fees.entries) {
      expect(
        [
          for (final one in read.fees)
            if (one.id == id) one.amount.minor,
        ],
        [-fee.minor],
        reason: 'fee $id in ${fee.code}, after ${log.last}',
      );
    }
    for (final fee in read.fees) {
      if (m.fees.containsKey(fee.id)) continue;
      final i = left.indexWhere(
        (f) =>
            (f.id == null || f.id == fee.id) &&
            f.accountId == fee.accountId &&
            f.amount == fee.amount,
      );
      expect(i, isNot(-1), reason: 'fee ${log.last}');
      left.removeAt(i);
      final was = old[fee.id];
      final now = Move(fee.accountId, m.day, -fee.amount.minor);
      if (was != null && was.account == now.account && was.minor == now.minor) {
        now
          ..code = was.code
          ..typed = was.typed
          ..realised = was.realised
          ..held = was.held && m.day <= statements[now.account]!.$1;
      }
      m.fees[fee.id!] = now;
    }
    expect(left, isEmpty, reason: 'fees of ${log.last}');
  }

  /// What [m] does to the accounts, as it is now.
  List<(String, int, int)> movesOf(Model? m) => [
    for (final move in m?.moves() ?? const <Move>[])
      (move.account, move.day, move.minor),
  ];

  /// What they did to [a] at the end of [day].
  int upTo(String a, int day, List<(String, int, int)> moves) => [
    for (final (on, at, minor) in moves)
      if (on == a && at <= day && !isOpenedWith(a, at)) minor,
  ].fold(0, (sum, minor) => sum + minor);

  // Every count: where, of which day, the line that it wrote, what was found.
  final sheets = <(String, int, Model?, int)>[];

  /// What the ledger says was in [a] at the end of [day].
  int inside(String a, int day) {
    var has = opening[a]!;
    for (final m in all) {
      has += upTo(a, day, movesOf(m));
    }
    return has;
  }

  /// Whether [m] still says what nobody can explain about [a].
  bool isGap(String a, Model m) =>
      !m.deleted &&
      !m.heldOut &&
      m.kind == 'pay' &&
      m.account == a &&
      m.originalCode == null &&
      m.cover == null &&
      m.fees.isEmpty &&
      m.splits.length == 1 &&
      m.splits.single.$1 == untracked;

  /// What nobody could explain on the statements of [a], the oldest first.
  List<Model> gapsOf(String a) => [
    for (var day = 1; day <= 22; day++)
      for (final m in all)
        if (!m.deleted && m.isUnexplained && m.account == a && m.day == day) m,
  ];

  /// The rows of [m] on [a], and how a statement confirms each.
  List<Row> rowsOn(String a, Model m) {
    bool waits(String? code, int? typed, {required bool realised}) =>
        code != null &&
        !realised &&
        tables.convert(typed!, code, codes[a]!, m.day) == null;
    if (m.deleted) return const [];
    return [
      if (m.account == a)
        (
          id: m.id,
          day: m.day,
          minor: m.kind == 'pay' ? m.own : -m.minor,
          held: m.heldOut,
          isWaiting:
              m.kind == 'pay' &&
              waits(m.originalCode, m.originalMinor, realised: m.realised),
          isGuess: m.originalCode != null && !m.realised,
          confirm: () => m
            ..heldOut = true
            ..realised = m.originalCode != null,
        ),
      if (m.kind == 'move' && m.to == a)
        (
          id: '',
          day: m.arrivalDay ?? m.day,
          minor: m.received!,
          held: m.heldIn,
          isWaiting: false,
          isGuess: false,
          confirm: () => m.heldIn = true,
        ),
      if (m.cover case final cover? when cover.account == a)
        (
          id: 'cover of ${m.id}',
          day: m.day,
          minor: cover.minor,
          held: cover.held,
          isWaiting: false,
          isGuess: false,
          confirm: () => cover.held = true,
        ),
      for (final MapEntry(key: id, value: fee) in m.fees.entries)
        if (fee.account == a)
          (
            id: id,
            day: m.day,
            minor: fee.minor,
            held: fee.held,
            isWaiting: waits(fee.code, fee.typed, realised: fee.realised),
            isGuess: fee.follows,
            confirm: () => fee
              ..held = true
              ..realised = fee.code != null,
          ),
    ];
  }

  void leave(Model gap, int minor) {
    gap
      ..edits += 1
      ..deleted = minor == 0;
    if (minor == 0) return;
    gap
      ..minor = minor
      ..splits = [(gap.splits.single.$1, minor)];
  }

  // A new entry, and what the user said that the counts held of it.
  (Model, List<(ExplainedCount, String, Model, int)>)? sayable;

  /// The days when [a] comes to what the last count of that day found.
  Set<int> rightOn(String a) => {
    for (final day in {
      for (final one in sheets)
        if (one.$1 == a) one.$2,
    })
      if (inside(a, day) ==
          sheets.lastWhere((one) => one.$1 == a && one.$2 == day).$4)
        day,
  };

  /// The user is asked whether a count held [m], which was just saved, and says
  /// so half of the time.
  Future<void> hold(
    Model m,
    List<ExplainedCount> asked, {
    required bool isNew,
  }) async {
    if (!isNew) {
      expect(asked, isEmpty, reason: 'a change, seed $seed ${log.last}');
      return;
    }
    final moves = movesOf(m);
    int moved(String a, int day) => upTo(a, day, moves);
    final expected = <String, (Model, int, int, int)>{};
    for (final a in cash) {
      // The days are two, and those of one day are in the order they came.
      final mine = [
        for (final day in [15, 22])
          for (final sheet in sheets)
            if (sheet.$1 == a && sheet.$2 == day) sheet,
      ];
      for (final (i, (_, day, gap, _)) in mine.indexed) {
        final by = moved(a, day);
        if (gap == null || !isGap(a, gap)) continue;
        if (gap.minor.sign * by <= 0) continue;
        // Too exact for chance to meet: `counting_test.dart` holds both.
        final later = mine.skip(i);
        if (later.any((one) => moved(a, one.$2) != by)) continue;
        if (later.any((one) => rightOn(a).contains(one.$2))) continue;
        final left = max(0, gap.minor.abs() - by.abs()) * gap.minor.sign;
        expected[a] = (gap, gap.minor, left, day);
        break;
      }
    }
    for (final a in accounts) {
      if (cash.contains(a)) continue;
      final by = [
        for (final (account, day, _) in moves)
          if (account == a) day,
      ];
      for (final gap in gapsOf(a)) {
        final moved = upTo(a, gap.day, moves);
        if (moved.sign != gap.minor.sign || moved.abs() > gap.minor.abs()) {
          continue;
        }
        if (by.any((day) => day > gap.day)) continue;
        expected[a] = (gap, gap.minor, gap.minor - moved, gap.day);
        break;
      }
    }
    expect(
      {
        for (final one in asked)
          one.accountId: (one.day, one.gap.minor, one.left.minor),
      },
      expected.map((a, one) => MapEntry(a, (d(one.$4), one.$2, one.$3))),
      reason: 'what a count may have held, seed $seed ${log.last}',
    );
    final said = <(ExplainedCount, String, Model, int)>[];
    for (final one in asked) {
      final a = one.accountId;
      final (gap, before, left, _) = expected[a]!;
      if (y.nextBool()) {
        met['not held'] = met['not held']! + 1;
        continue;
      }
      log.add('held ${m.id} by ${gap.id} $before>$left');
      expect(one.isStatement, gap.isUnexplained);
      if (one.isStatement) {
        await store.counts.explain(one, changeAt(minute++), by: m.id);
        met['held by a statement'] = met['held by a statement']! + 1;
        leave(gap, left);
        for (final row in rowsOn(a, m)) {
          if (!row.held && !row.isWaiting) row.confirm();
        }
        said.add((one, a, gap, before - left));
        continue;
      }
      await store.counts.explain(one, changeAt(minute++));
      final what = left == 0 ? 'held whole' : 'held';
      met[what] = met[what]! + 1;
      final day = expected[a]!.$4;
      final held = inside(a, day);
      final right = rightOn(a);
      leave(gap, left);
      expect(rightOn(a), containsAll(right), reason: log.last);
      said.add((one, a, gap, before - left));
      // It was held all along: nothing moves, but what is more than the gap.
      final by = moved(a, day);
      final rest = max(0, by.abs() - before.abs()) * by.sign;
      expect(inside(a, day), held - by + rest, reason: log.last);
    }
    if (said.isNotEmpty) sayable = (m, said);
  }

  /// The last day to use what arrives, now and then (`LED-015`).
  Day? someDay() => e.nextInt(3) == 0 ? d(20 + e.nextInt(12)) : null;

  Future<void> pay(Model? before) async {
    final a = before != null && r.nextBool() ? before.account : pick(accounts);
    final code = codes[a]!;
    final day = 1 + r.nextInt(22);
    final sign = r.nextInt(5) == 0 ? 1 : -1;
    final foreign = r.nextInt(3) == 0;
    var minor = sign * (1 + r.nextInt(90000));
    ForeignAmount? abroad;
    var realised = false;
    String? originalCode;
    int? original;
    if (foreign) {
      originalCode = pick([
        for (final c in exps.keys)
          if (c != code) c,
      ]);
      original = sign * (2000 + r.nextInt(900000));
      final from = money(original, originalCode!);
      if (r.nextInt(3) == 0) {
        realised = true;
        abroad = ForeignAmount(
          original: from,
          status: FxStatus.realised,
          source: FxSource.user,
          rate: realisedRate(from: from, to: money(minor, code)),
        );
      } else {
        final found = estimate(
          from,
          Currency.of(code),
          rates: await store.rates.on(d(day)),
          day: d(day),
        );
        final mine = tables.convert(original, originalCode, code, day);
        expect(
          found.amount.minor,
          mine ?? 0,
          reason: '$original $originalCode>$code day $day ${tables.of}',
        );
        minor = found.amount.minor;
        abroad = found.foreign;
      }
    }
    final waiting = foreign && !realised && minor == 0;
    final pieces = waiting ? 1 : 1 + max<int>(0, r.nextInt(6) - 2);
    // Abroad, what is divided is what was charged.
    final typed = foreign && pieces > 1 ? parts(original!, pieces) : <int>[];
    final cut = typed.isEmpty
        ? parts(minor, pieces)
        : [
            for (final share in rescale([
              for (final part in typed) Split(amount: money(part, code)),
            ], money(minor, code)))
              share.amount.minor,
          ];
    final cats = [
      for (final _ in cut)
        if (r.nextInt(5) == 0) null else pick(categories),
    ];
    final fees = someFees(before);
    final note = pick(notes);
    final payee = 'p${r.nextInt(5)}';
    // Most of what goes to one shop is of one kind.
    if (w.nextInt(5) > 0 && (payee == 'p0' || payee == 'p1')) {
      cats.fillRange(0, cats.length, categories[payee == 'p0' ? 0 : 1]);
    }
    final tags = {for (var i = r.nextInt(3); i > 0; i--) 't${r.nextInt(4)}'};
    final isMarked = before != null && before.isExpected
        ? s.nextInt(5) > 0
        : s.nextInt(5) < 2;
    final isOccasional = z.nextInt(4) == 0;
    // Another account gives a part of it, often the one that did before.
    final was = before?.cover;
    final givers = [
      for (final other in accounts)
        if (other != a && codes[other] == code) other,
    ];
    Move? cover;
    if (!foreign && minor < -1 && givers.isNotEmpty && c.nextInt(3) > 0) {
      final isKept = was != null && was.minor > minor && c.nextInt(3) > 0;
      cover = Move(
        givers[c.nextInt(givers.length)],
        day,
        isKept ? was.minor : -1 - c.nextInt(-minor - 1),
      );
    }
    final until = minor > 0 ? someDay() : null;
    // Money that comes in is for nobody, whatever is said.
    final said = [
      for (final _ in cut)
        if (n.nextInt(3) == 0) null else 'n${n.nextInt(4)}',
    ];
    final living = [
      for (final one in happenings)
        if (!one.deleted) one,
    ];
    final event = living.isEmpty || g.nextInt(3) == 0
        ? null
        : living[g.nextInt(living.length)];
    log.add(
      'pay ${before?.id} $a $code d$day $minor $cut $originalCode '
      '${cover?.account} ${cover?.minor} ${event?.name}',
    );
    final entry = Payment(
      id: before?.id,
      accountId: a,
      day: d(day),
      amount: money(minor, code),
      splits: [
        for (final (i, part) in cut.indexed)
          Split(
            amount: money(part, code),
            original: typed.isEmpty ? null : money(typed[i], originalCode!),
            categoryId: cats[i],
            // The same one, however it is typed.
            person: n.nextBool() ? said[i] : said[i]?.toUpperCase(),
            source: isChosen(cats[i])
                ? CategorySource.user
                : CategorySource.payeeDefault,
          ),
      ],
      foreign: abroad,
      fees: fees,
      payee: payee,
      rawText: texts[before?.id],
      note: note,
      tags: tags,
      isExpectedBack: isMarked,
      isOccasional: isOccasional,
      event: inEntry(event),
      expiresOn: until,
      cover: switch (cover) {
        Move(:final account, minor: final given) => (
          accountId: account,
          amount: money(-given, code),
        ),
        null => null,
      },
    );
    final asked = await store.counts.explainedBy(entry);
    await refused(
      isHeld(before),
      () => store.entries.save([entry], changeAt(minute++)),
    );
    // What the form says of the limits is what the save leaves of them. A fee
    // and a repayment change more than the form speaks of.
    final isAlone =
        fees.isEmpty &&
        (before == null ||
            before.fees.isEmpty &&
                before.repays == null &&
                !all.any((one) => one.repays == before));
    final told = !isAlone
        ? const <SaidLimit>[]
        : (await store.budgets.watchRunning(today: d(22)).first).after(entry);
    final id = (await store.entries.save(
      [entry],
      changeAt(minute++),
      evenReconciled: isHeld(before),
    )).single;
    if (told.isNotEmpty) {
      final budget = await store.budgets.watch(on: d(22), today: d(22)).first;
      for (final (:key, :effect) in told) {
        met['said'] = met['said']! + 1;
        if (effect.crosses) met['crossed'] = met['crossed']! + 1;
        expect(
          effect.after.remaining,
          budget.lines.firstWhere((line) => line.key == key).state.remaining,
          reason: 'said of $key, seed $seed ${log.last}',
        );
      }
    }
    // What a bank said is worth nothing on another account.
    final hasMoved = before != null && before.account != a;
    final m = before ?? Model(id, 'pay');
    if (before == null) {
      all.add(m);
    } else {
      m.heldOut =
          stays(m.heldOut, m.account, m.minor, a, minor, day) &&
          (!foreign || realised) &&
          was?.minor == cover?.minor;
      if (was != null && was.held) {
        met['covered, and confirmed'] = met['covered, and confirmed']! + 1;
      }
      if (cover != null && was != null) {
        cover.held = stays(
          was.held,
          was.account,
          was.minor,
          cover.account,
          cover.minor,
          day,
        );
        if (was.held && !cover.held) {
          met['covered, and released'] = met['covered, and released']! + 1;
        }
      }
    }
    final how = switch ((was, cover)) {
      (null, null) => null,
      (null, _) => 'covered',
      (_, null) => 'covered no more',
      _ => 'covered otherwise',
    };
    if (how != null) met[how] = met[how]! + 1;
    m
      ..account = a
      ..day = day
      ..minor = minor
      ..cover = cover
      ..splits = [for (final (i, part) in cut.indexed) (cats[i], part)]
      ..typed = typed
      ..originalCode = originalCode
      ..originalMinor = original
      ..realised = realised
      ..until = until
      ..note = note
      ..payee = payee
      ..tags = tags
      // Money that came in is not expected back.
      ..isExpected = isMarked && sign < 0
      // Nor is it an expense.
      ..isOccasional = isOccasional && sign < 0
      // The form shows no event that was deleted: saying none is not meant
      // for it.
      ..event = sign > 0
          ? null
          : event ?? ((m.event?.deleted ?? false) ? m.event : null);
    if (m.isIn != null) {
      met['bought for an event'] = met['bought for an event']! + 1;
    }
    if (m.isLoan) met['lent no more'] = met['lent no more']! + 1;
    m.isLoan = false;
    whom[id] = [
      for (final name in said)
        if (sign < 0) name else null,
    ];
    people.addAll([...?whom[id]].nonNulls);
    guessed.remove(m.id);
    agreed.remove(m.id);
    m.edits++;
    if (hasMoved) m.line = null;
    await readFees(m, fees);
    await hold(m, asked, isNew: before == null);
  }

  Future<Map<String, String>> idsOfNames() async => {
    for (final one in await store.people.watch().first)
      one.name.toLowerCase(): one.id,
  };

  /// A name is changed, joined to another one, or removed.
  Future<void> rename() async {
    if (people.isEmpty) return;
    final ids = await idsOfNames();
    final from = people.elementAt(n.nextInt(people.length));
    final others = {...people}..remove(from);
    final String? into;
    switch (n.nextInt(3)) {
      case 0:
        into = 'n${n.nextInt(4)}';
        if (into == from) return;
        log.add('name $from > $into');
        if (others.contains(into)) {
          await expectLater(
            store.people.rename(ids[from]!, into, changeAt(minute++)),
            throwsA(isA<NameTaken>()),
          );
          return;
        }
        await store.people.rename(ids[from]!, into, changeAt(minute++));
        met['name changed'] = met['name changed']! + 1;
      case 1:
        if (others.isEmpty) return;
        into = others.elementAt(n.nextInt(others.length));
        log.add('names $from + $into');
        await store.people.merge(
          from: ids[from]!,
          into: ids[into]!,
          change: changeAt(minute++),
        );
        met['names joined'] = met['names joined']! + 1;
      default:
        into = null;
        log.add('no name $from');
        if (owing.any((one) => one.name == from) ||
            all.any((m) => m.isLoan && forWhom(m).single == from)) {
          await expectLater(
            store.people.remove(ids[from]!, changeAt(minute++)),
            throwsA(isA<NameInLoans>()),
          );
          met['name in loans'] = met['name in loans']! + 1;
          return;
        }
        await store.people.remove(ids[from]!, changeAt(minute++));
        met['name removed'] = met['name removed']! + 1;
    }
    people.remove(from);
    if (into != null) people.add(into);
    // Those that are deleted too: an undo finds them right.
    for (final names in whom.values) {
      for (final (i, name) in names.indexed) {
        if (name == from) names[i] = into;
      }
    }
    for (final (i, one) in owing.indexed) {
      if (one.name != from) continue;
      owing[i] = (name: into!, code: one.code, minor: one.minor);
    }
  }

  /// What each name owes, by the currency that was typed.
  Map<(String, String), int> owed() {
    final sums = <(String, String), int>{};
    for (final (:name, :code, :minor) in owing) {
      sums[(name, code)] = (sums[(name, code)] ?? 0) + minor;
    }
    for (final m in all) {
      if (m.deleted || !m.isLoan) continue;
      final key = (forWhom(m).single!, m.originalCode ?? codes[m.account]!);
      sums[key] = (sums[key] ?? 0) - (m.originalMinor ?? m.minor);
    }
    return sums;
  }

  /// Money is lent, borrowed or given back; an entry turns out to be that; or
  /// the user says what is owed.
  Future<void> lend() async {
    final name = o.nextInt(4) == 0 ? 'p3' : 'n${o.nextInt(4)}';
    final ids = await idsOfNames();
    if (o.nextInt(4) == 0) {
      final open = [
        for (final MapEntry(:key, :value) in owed().entries)
          if (value != 0) key,
      ];
      if (open.isNotEmpty && o.nextInt(3) > 0) {
        final (who, code) = open[o.nextInt(open.length)];
        final minor = -owed()[(who, code)]!;
        log.add('settled $who $code $minor');
        await store.loans.settle(
          ids[who]!,
          Currency.of(code),
          changeAt(minute++),
        );
        owing.add((name: who, code: code, minor: minor));
        met['settled'] = met['settled']! + 1;
      } else {
        final code = codes.values.elementAt(o.nextInt(codes.length));
        final minor = o.nextInt(60000) - 20000;
        if (minor == 0) return;
        log.add('owed before $name $code $minor');
        await store.loans.start(
          name,
          money(minor, code),
          d(1 + o.nextInt(22)),
          changeAt(minute++),
        );
        owing.add((name: name, code: code, minor: minor));
        people.add(name);
        met['owed before'] = met['owed before']! + 1;
      }
      return;
    }
    final some = [
      for (final m in all)
        if (!m.deleted && m.kind == 'pay' && !m.isUnexplained) m,
    ];
    final m = some.isEmpty || o.nextInt(3) == 0
        ? null
        : some[o.nextInt(some.length)];
    final read = m == null
        ? null
        : (await store.entries.read(m.id))! as Payment;
    final account = m?.account ?? accounts[o.nextInt(accounts.length)];
    final sum =
        read?.amount ??
        money(
          (o.nextBool() ? 1 : -1) * (1 + o.nextInt(90000)),
          codes[account]!,
        );
    final day = read?.day ?? d(1 + o.nextInt(22));
    log.add('lend ${m?.id} $name $account $day $sum');
    final entry = Payment(
      id: m?.id,
      accountId: account,
      day: day,
      amount: sum,
      splits: [Split(amount: sum, person: name)],
      foreign: read?.foreign,
      rawText: read?.rawText,
      note: read?.note,
      tags: read?.tags ?? const {},
      expiresOn: read?.expiresOn,
      isLoan: true,
    );
    final bars = {
      if (m != null) ...{
        if (!(m.repays?.deleted ?? true) ||
            all.any((one) => one.repays == m && !one.deleted))
          LoanBar.repayment,
        if (m.fees.isNotEmpty) LoanBar.fee,
        if (m.cover != null) LoanBar.covered,
        if (m.isFromCount) LoanBar.counted,
      },
    };
    if (m != null) {
      expect(
        await store.loans.whyNot(m.id, today),
        bars,
        reason: 'seed $seed ${log.last}',
      );
    }
    if (bars.isNotEmpty) {
      await expectLater(
        store.entries.save([entry], changeAt(minute++), evenReconciled: true),
        throwsA(isA<NoLoan>()),
      );
      met['no loan'] = met['no loan']! + 1;
      return;
    }
    final asked = await store.counts.explainedBy(entry);
    final held = isHeld(m);
    await refused(held, () => store.entries.save([entry], changeAt(minute++)));
    final id = (await store.entries.save(
      [entry],
      changeAt(minute++),
      evenReconciled: held,
    )).single;
    final what = m == null ? 'lent' : 'lent all along';
    met[what] = met[what]! + 1;
    final now = m ?? Model(id, 'pay')
      ..account = account
      ..day = day.day
      ..minor = sum.minor;
    if (m == null) all.add(now);
    now
      ..isLoan = true
      ..splits = [(lending, sum.minor)]
      ..typed = []
      ..payee = null
      ..isExpected = false
      ..isOccasional = false
      ..event = null
      ..edits += 1
      ..heldOut = now.heldOut && now.day <= (statements[now.account]?.$1 ?? 0);
    whom[id] = [name];
    people.add(name);
    guessed.remove(id);
    agreed.remove(id);
    await hold(now, asked, isNew: m == null);
  }

  Future<void> loansHold() async {
    final named = {
      for (final MapEntry(key: name, value: id) in (await idsOfNames()).entries)
        id: name,
    };
    expect(
      {
        for (final one in await store.loans.watch(d(22)).first)
          if (one.trail.lines.isNotEmpty)
            (named[one.personId], one.currency.code): one.trail.now.minor,
      },
      owed(),
      reason: 'loans, seed $seed after ${log.last}',
    );
  }

  /// The user changes nothing but what another account gave of [m].
  Future<void> cover(Model m) async {
    final code = codes[m.account]!;
    final others = [
      for (final other in accounts)
        if (other != m.account && codes[other] == code) other,
    ];
    if (m.originalCode != null || m.minor >= -1 || others.isEmpty) return;
    final was = m.cover;
    final now = switch (c.nextInt(4)) {
      0 => null,
      // As it was.
      1 => was,
      _ => Move(
        others[c.nextInt(others.length)],
        m.day,
        -1 - c.nextInt(-m.minor - 1),
      ),
    };
    log.add('cover ${m.id} ${was?.minor} > ${now?.account} ${now?.minor}');
    final read = (await store.entries.read(m.id))! as Payment;
    final entry = Payment(
      id: read.id,
      accountId: read.accountId,
      day: read.day,
      amount: read.amount,
      splits: read.splits,
      fees: read.fees,
      payee: read.payee,
      rawText: read.rawText,
      note: read.note,
      tags: read.tags,
      isExpectedBack: read.isExpectedBack,
      isOccasional: read.isOccasional,
      event: read.event,
      expiresOn: read.expiresOn,
      cover: now == null
          ? null
          : (accountId: now.account, amount: money(-now.minor, code)),
    );
    final isKept = was?.account == now?.account && was?.minor == now?.minor;
    final held = isHeld(m);
    await refused(held, () => store.entries.save([entry], changeAt(minute++)));
    await store.entries.save([entry], changeAt(minute++), evenReconciled: held);
    met['covered otherwise'] = met['covered otherwise']! + 1;
    if (held && !isKept) {
      met['covered, and released'] = met['covered, and released']! + 1;
    }
    if (isKept) {
      now?.held = was!.held && m.day <= statements[was.account]!.$1;
    }
    m
      ..cover = now
      ..heldOut =
          m.heldOut &&
          m.day <= statements[m.account]!.$1 &&
          was?.minor == now?.minor;
    await readFees(m, read.fees);
  }

  Future<void> move(Model? before, {bool isTurned = false}) async {
    var from = pick(accounts);
    var to = pick(accounts);
    if (isTurned) {
      (from, to) = (before!.to!, before.account);
    } else if (before != null) {
      switch (r.nextInt(4)) {
        case 0:
          (from, to) = (before.account, before.to!);
        case 1:
          (from, to) = (before.to!, before.account);
        case 2:
          from = before.account;
      }
    }
    while (to == from) {
      to = pick(accounts);
    }
    final (a, b) = (codes[from]!, codes[to]!);
    final sent = 1 + r.nextInt(500000);
    final received = a == b ? sent : 1 + r.nextInt(900000);
    final day = 1 + r.nextInt(22);
    final arrival = r.nextInt(4) == 0 ? min(22, day + 1 + r.nextInt(3)) : null;
    final fees = someFees(before);
    final note = pick(notes);
    final until = someDay();
    log.add(
      'move ${before?.id} $from>$to $a>$b d$day/$arrival $sent>$received',
    );
    final entry = Transfer(
      id: before?.id,
      fromId: from,
      toId: to,
      day: d(day),
      arrivalDay: arrival == null ? null : d(arrival),
      sent: money(sent, a),
      received: money(received, b),
      fees: fees,
      note: note,
      expiresOn: until,
    );
    final asked = await store.counts.explainedBy(entry);
    await refused(
      isHeld(before),
      () => store.entries.save([entry], changeAt(minute++)),
    );
    final id = (await store.entries.save(
      [entry],
      changeAt(minute++),
      evenReconciled: isHeld(before),
    )).single;
    final m = before ?? Model(id, 'move');
    if (before?.twin case final twin?) {
      final isOut = before!.id == twin.row;
      final isOutNow = id == twin.row;
      if (isOut != isOutNow) met['turned'] = met['turned']! + 1;
      final (was, other) = isOut
          ? (before.account, before.to)
          : (before.to, before.account);
      if (was != (isOutNow ? from : to)) twin.line = null;
      if (other != (isOutNow ? to : from)) twin.other.line = null;
    }
    if (before == null) {
      all.add(m);
    } else {
      m
        ..heldOut = stays(m.heldOut, m.account, m.minor, from, sent, day)
        ..heldIn = stays(
          m.heldIn,
          m.to!,
          m.received!,
          to,
          received,
          arrival ?? day, //
        );
    }
    m
      ..id = id
      ..until = until
      ..account = from
      ..to = to
      ..day = day
      ..arrivalDay = arrival
      ..minor = sent
      ..received = received
      ..tags = {}
      ..note = note;
    await readFees(m, fees);
    await hold(m, asked, isNew: before == null);
  }

  /// The parts of [m] once its amount is another: the shares of what was typed,
  /// within one unit.
  Future<void> reshare(Model m) async {
    final read = (await store.entries.read(m.id))! as Payment;
    for (final (i, split) in read.splits.indexed) {
      if (m.typed.isNotEmpty) {
        final share = m.minor * m.typed[i] / m.originalMinor!;
        expect((split.amount.minor - share).abs(), lessThan(1));
      }
      expect(split.categoryId, m.splits[i].$1);
    }
    m.splits = [
      for (final split in read.splits) (split.categoryId, split.amount.minor),
    ];
  }

  Future<void> settle() async {
    // Estimates follow the rate of their day; the parts are read back and
    // checked for their sum below.
    for (final m in all) {
      if (m.deleted) continue;
      for (final fee in m.fees.values) {
        if (fee.follows) fee.minor = worth(fee, m.day);
      }
    }
    for (final m in all) {
      if (m.deleted || m.originalCode == null || m.realised) continue;
      final now = tables.convert(
        m.originalMinor!,
        m.originalCode!,
        codes[m.account]!,
        m.day,
      );
      if ((now ?? 0) != m.minor) {
        m.minor = now ?? 0;
        final read = (await store.entries.read(m.id))! as Payment;
        if (read.amount.minor != m.minor) {
          final f = read.foreign!;
          fail(
            'STALE ${m.originalMinor} ${m.originalCode}>${codes[m.account]} '
            'd${m.day} has ${read.amount.minor} wants ${m.minor} rateDay '
            '${f.rateDay} source ${f.source?.name} status ${f.status.name} ref '
            '${f.reference?.day} ${f.reference?.kind.name} '
            'after ${log.last} tables ${tables.of}',
          );
        }
        await reshare(m);
      }
    }
  }

  FxRate rateOf(String base, String quote, int value, int day, FxProvider by) =>
      FxRate(
        base: Currency.of(base),
        quote: Currency.of(quote),
        value: Decimal.parse(
          '${value ~/ 1000000}.${'${value % 1000000}'.padLeft(6, '0')}',
        ),
        day: d(day),
        provider: by,
      );

  Future<void> typedRate() async {
    var (a, b) = pick([
      ('EUR', 'TND'), ('USD', 'TND'), ('EUR', 'USD'), //
      ('JPY', 'USD'), ('GBP', 'JPY'), ('JPY', 'TND'),
    ]);
    if (r.nextBool()) (a, b) = (b, a);
    final day = 1 + r.nextInt(22);
    final value = 18000 + r.nextInt(4000000);
    (tables.user[Tables.pair(a, b)] ??= {})[day] = (a, value);
    log.add('typed $a>$b d$day $value');
    await store.rates.type(
      rateOf(a, b, value, day, FxProvider.user),
      changeAt(minute++),
    );
    await settle();
  }

  /// An answer of the service: new tables, some corrected, and the last one
  /// again for the day of the question.
  Future<void> table() async {
    final key = pick([
      'EUR>TND', 'USD>TND', 'JPY>TND', 'GBP>TND', //
      'EUR>USD', 'EUR>JPY', 'EUR>GBP',
    ]);
    final known = tables.of.putIfAbsent(key, () => {});
    for (var i = r.nextInt(3); i >= 0; i--) {
      known[1 + r.nextInt(22)] = 18000 + r.nextInt(4000000);
    }
    final [base, quote] = key.split('>');
    final days = known.keys.toList()..sort();
    final asked = days.last + r.nextInt(3);
    log.add('rate $key $known asked d$asked');
    final by = quote == 'TND' ? FxProvider.bct : FxProvider.ecb;
    await store.rates.keep([
      for (final day in {...days, asked})
        DatedRate(
          day: d(day),
          rate: rateOf(
            base,
            quote,
            known[min(day, days.last)]!,
            min(day, days.last),
            by,
          ),
        ),
    ], changeAt(minute++));
    await settle();
  }

  /// A fee is opened on its own: it was taken in another currency.
  Future<void> feeAbroad(Model m) async {
    final id = pick(m.fees.keys.toList());
    final fee = m.fees[id]!;
    final into = codes[fee.account]!;
    final code = pick([
      for (final c in exps.keys)
        if (c != into) c,
    ]);
    final typed = -(2000 + r.nextInt(900000));
    final found = estimate(
      money(typed, code),
      Currency.of(into),
      rates: await store.rates.on(d(m.day)),
      day: d(m.day),
    );
    final shares = found.amount.isZero
        ? <int>[]
        : parts(typed, 1 + r.nextInt(3));
    log.add('fee abroad $id $typed $code>$into d${m.day}');
    final entry = Payment(
      id: id,
      accountId: fee.account,
      day: d(m.day),
      amount: found.amount,
      foreign: found.foreign,
      feeOfId: m.id,
      splits: shares.length < 2
          ? [
              Split(
                amount: found.amount,
                categoryId: feeCategory,
                source: CategorySource.user,
              ),
            ]
          : rescale([
              for (final share in shares)
                Split(
                  amount: money(share, into),
                  original: money(share, code),
                  categoryId: feeCategory,
                  source: CategorySource.user,
                ),
            ], found.amount),
    );
    await refused(
      fee.held,
      () => store.entries.save([entry], changeAt(minute++)),
    );
    await store.entries.save(
      [entry],
      changeAt(minute++),
      evenReconciled: fee.held,
    );
    fee
      ..held = false
      ..realised = false
      ..code = code
      ..typed = typed;
    fee.minor = worth(fee, m.day);
  }

  /// A purse is counted on the 22nd, which is today, or was on the 15th. The
  /// gap is one more line, and an entry like any other from there on.
  Future<void> count() async {
    final a = pick(cash);
    final day = y.nextInt(3) == 0 ? 15 : 22;
    final has = inside(a, day);
    final found = r.nextInt(4) == 0 ? max(0, has) : r.nextInt(300000);
    log.add('count $a on $day has $has found $found');
    final Change(:at, :newId) = changeAt(minute++);
    Future<void> save(int expected) => store.counts.save(
      a,
      counted: money(found, codes[a]!),
      expected: money(expected, codes[a]!),
      change: Change(at: at, today: d(day), newId: newId),
    );
    await expectLater(save(has + 1), throwsA(isA<BalanceMoved>()));
    await save(has);
    counted[a] = (day, found);
    final row = await db
        .customSelect('SELECT * FROM cash_count ORDER BY created_at DESC')
        .get();
    expect(row.first.read<int>('expected_minor'), has, reason: log.last);
    final made = row.first.readNullable<String>('adjustment_transaction_id');
    expect(made == null, found == has, reason: log.last);
    if (made == null) {
      sheets.add((a, day, null, found));
      return;
    }
    final gap = Model(made, 'pay')
      ..account = a
      ..day = day
      ..isFromCount = true
      ..minor = found - has
      ..splits = [(untracked, found - has)];
    all.add(gap);
    sheets.add((a, day, gap, found));
  }

  // How often each way to say what repaid what was played, and each way a
  // purchase came back.
  final said = {
    'link': 0, 'refused': 0, 'given': 0, 'none': 0, //
    'several': 0, 'whole': 0, 'in part': 0, 'abroad': 0, 'unmarked': 0,
    'beyond': 0, 'occasional': 0,
  };

  /// The user says what repaid a purchase, from either side, or takes it back.
  Future<void> repay() async {
    // A shop gives money back that nobody waited for.
    final isAsked = s.nextInt(5) > 0;
    final expected = [
      for (final m in all)
        if (m.isOutgoing && (m.isExpected || !isAsked)) m,
    ];
    final came = [
      for (final m in all)
        if (m.isIncoming) m,
    ];
    if (expected.isEmpty || came.isEmpty) return;
    // Often the same few, so that some are repaid by several.
    final m = expected[s.nextInt(min(3, expected.length))];
    final by = came[s.nextInt(came.length)];
    void count(String what) => said[what] = said[what]! + 1;
    log.add('repay ${m.id} by ${by.id}');
    switch (s.nextInt(8)) {
      case 0:
        count('none');
        await store.repayments.assign(by.id, null, changeAt(minute++));
        by.repays = null;
      case 1:
        // Taken from the purchase it repaid, if there was one.
        count('given');
        await store.repayments.assign(by.id, m.id, changeAt(minute++));
        by.repays = m;
      case _:
        final link = store.repayments.link(m.id, by.id, changeAt(minute++));
        if (by.repays case final other? when other != m && other.isOutgoing) {
          count('refused');
          await expectLater(link, throwsArgumentError);
          return;
        }
        count('link');
        await link;
        by.repays = m;
    }
  }

  /// Whether the amount of [m] waits for a rate.
  bool waits(Model m) =>
      m.originalCode != null &&
      !m.realised &&
      tables.convert(
            m.originalMinor!,
            m.originalCode!,
            codes[m.account]!,
            m.day,
          ) ==
          null;

  /// What came back for [m], and how many repayments nobody can tell.
  (int, int) backFor(Model m) {
    var (back, unknown) = (0, 0);
    for (final by in all) {
      if (by.repays != m || !by.isIncoming) continue;
      final (code, into) = (codes[by.account]!, codes[m.account]!);
      final worth = waits(by)
          ? null
          : code == into
          ? by.minor
          : tables.convert(by.minor, code, into, by.day);
      if (code != into) said['abroad'] = said['abroad']! + 1;
      worth == null ? unknown++ : back += worth;
    }
    return (back, unknown);
  }

  /// What is still expected back, and both ends of each link.
  Future<void> repaymentsHold() async {
    const filter = EntryFilter(isAwaited: true);
    final found = await store.entries.watchFound(filter, limit: 100000).first;
    final why = 'seed $seed after ${log.last}';
    expect(
      {for (final entry in found.entries) entry.id},
      {
        for (final m in all)
          if (m.isOutgoing &&
              m.isExpected &&
              (waits(m) || backFor(m).$1 < -m.minor))
            m.id,
      },
      reason: why,
    );
    for (final m in {
      for (final by in all)
        if (by.isIncoming) ?by.repays,
    }) {
      final linked = {
        for (final one in await store.repayments.watchCameIn(m.id).first)
          if (one.isLinked) one.payment.id,
      };
      final mine = {
        for (final by in all)
          if (by.repays == m && by.isIncoming) by.id,
      };
      // One that was made an income is told what would repay it.
      expect(linked, m.deleted ? isEmpty : mine, reason: why);
      expect(
        (await db.cameBack('p.id = ?', [Variable(m.id)])).keys,
        m.isOutgoing ? [m.id] : isEmpty,
        reason: why,
      );
      if (mine.length > 1) said['several'] = said['several']! + 1;
      final by = all.firstWhere((by) => by.repays == m && by.isIncoming);
      final repaid = await store.repayments.watchRepaid(by.id).first;
      expect(repaid?.purchase.id, m.isOutgoing ? m.id : null, reason: why);
      if (!m.isOutgoing) continue;
      if (!m.isExpected) said['unmarked'] = said['unmarked']! + 1;
      final (back, unknown) = backFor(m);
      final sum = (await db.cameBack('p.id = ?', [Variable(m.id)]))[m.id];
      if (waits(m)) {
        expect(sum, isNull, reason: why);
        continue;
      }
      final cost = -m.minor;
      expect(
        (sum!.back.minor, sum.missing.minor, sum.beyond.minor),
        (min(back, cost), max(0, cost - back), max(0, back - cost)),
        reason: why,
      );
      expect(sum.unconverted, unknown, reason: why);
      final what = back < cost ? 'in part' : 'whole';
      said[what] = said[what]! + 1;
    }
  }

  /// A trip is written, changed, deleted or brought back, or the user puts
  /// some entries in one or in none.
  Future<void> happen() async {
    final there = [
      for (final one in happenings)
        if (!one.deleted) one,
    ];
    final gone = [
      for (final one in happenings)
        if (one.deleted) one,
    ];
    Future<String> write(Happening one, {String? id}) => store.events.save(
      (
        name: one.name,
        kind: EventKind.values[g.nextInt(EventKind.values.length)],
        first: d(1 + g.nextInt(10)),
        last: d(11 + g.nextInt(12)),
        currency: Currency.of(one.code),
        planned: g.nextBool() ? money(1 + g.nextInt(90000), one.code) : null,
        isOutOfUsual: one.isOut,
        isProposed: g.nextBool(),
      ),
      changeAt(minute++),
      id: id,
    );
    String someCode() => codes.values.elementAt(g.nextInt(codes.length));
    String kind;
    switch (g.nextInt(10)) {
      case 0 when there.length < 4:
      case _ when there.isEmpty && gone.isEmpty:
        kind = 'event';
        // Searches look for a part of it.
        final name = g.nextBool() ? 'Café ${happenings.length}' : 'Voyage';
        final one = Happening('', name, someCode(), isOut: g.nextBool());
        one.id = await write(one);
        happenings.add(one);
      case 1 when there.isNotEmpty:
        kind = 'event changed';
        final one = there[g.nextInt(there.length)]
          ..code = someCode()
          ..isOut = g.nextBool();
        await write(one, id: one.id);
      case 2 when there.isNotEmpty:
        kind = 'event deleted';
        final one = there[g.nextInt(there.length)];
        await store.events.delete(one.id, changeAt(minute++));
        one.deleted = true;
      case 3 || 4 when gone.isNotEmpty:
        kind = 'event back';
        final one = gone[g.nextInt(gone.length)];
        await store.events.bringBack(one.id, changeAt(minute++));
        one.deleted = false;
      case _ when all.isNotEmpty:
        final into = there.isEmpty || g.nextInt(3) == 0
            ? null
            : there[g.nextInt(there.length)];
        kind = into == null ? 'in no event' : 'put in an event';
        final some = {
          for (var i = 1 + g.nextInt(4); i > 0; i--) all[g.nextInt(all.length)],
        };
        // What is no expense is left as it is.
        final before = await store.events.put({
          for (final m in some) m.id: into?.id,
        }, changeAt(minute++));
        final moved = [
          for (final m in some)
            if (m.isOutgoing) m,
        ];
        expect(before, {
          for (final m in moved) m.id: m.event?.id,
        }, reason: 'seed $seed after ${log.last}');
        if (g.nextInt(4) == 0) {
          await store.events.put(before, changeAt(minute++));
        } else {
          for (final m in moved) {
            m.event = into;
          }
        }
        if (moved.isEmpty) return;
      case _:
        return;
    }
    log.add(kind);
    met[kind] = met[kind]! + 1;
  }

  /// Every event holds what the user put in it, and each expense costs what the
  /// account paid, less what came back, in the currency of the event.
  Future<void> eventsHold() async {
    final why = 'events, seed $seed after ${log.last}';
    final told = {
      for (final one in await store.events.watchSpent(d(22)).first)
        one.event.id: one,
    };
    expect(told.keys.toSet(), {
      for (final one in happenings)
        if (!one.deleted) one.id,
    }, reason: why);
    for (final one in happenings) {
      if (one.deleted) continue;
      final into = one.code;
      final cost = told[one.id]!.cost;
      final its = [
        for (final m in all)
          if (m.isIn == one) m,
      ];
      expect(told[one.id]!.expenses, its.length, reason: why);
      final expected = <String, int>{};
      final unknown = <String>{};
      var isSimple = true;
      void worth(String id, int minor, String code, int day) {
        final there = code == into
            ? minor
            : tables.convert(minor, code, into, day);
        if (there == null && minor != 0) {
          unknown.add(id);
        } else {
          expected[id] = there ?? 0;
        }
      }

      for (final m in its) {
        for (final MapEntry(key: id, value: fee) in m.fees.entries) {
          final of = codes[fee.account]!;
          if (fee.code == into && of != into) {
            expected[id] = -fee.typed!;
          } else if (fee.follows &&
              tables.convert(fee.typed!, fee.code!, of, fee.day) == null) {
            unknown.add(id);
          } else {
            worth(id, -fee.minor, of, fee.day);
          }
        }
        final own = codes[m.account]!;
        // Typed in the currency of the event, it is counted as it was typed:
        // what came back of it then is for the tests of the engine.
        if (m.originalCode == into && own != into) {
          isSimple = false;
          continue;
        }
        if (waits(m)) {
          unknown.add(m.id);
          continue;
        }
        final (back, _) = backFor(m);
        worth(m.id, max(0, -m.minor - back), own, m.day);
      }
      final costs = {
        for (final MapEntry(:key, :value) in cost.costs.entries)
          key: value.minor,
      };
      expect(
        {
          for (final MapEntry(:key, :value) in costs.entries)
            if (isSimple || expected.containsKey(key)) key: value,
        },
        expected,
        reason: why,
      );
      expect(cost.withoutRate, containsAll(unknown), reason: why);
      expect(
        cost.spent.minor,
        costs.values.fold(0, (a, b) => a + b),
        reason: why,
      );
      if (costs.isNotEmpty) {
        met['cost of an event'] = met['cost of an event']! + 1;
      }
    }
  }

  /// The result of the month until a day, by hand: one line after the other.
  Future<void> monthHolds() async {
    final until = z.nextBool() ? 22 : 1 + z.nextInt(22);
    final why = 'month until $until, seed $seed after ${log.last}';
    final sums = <(String, String), int>{};
    final ids = <(String, String), Set<String>>{};
    // For each name: what is left of its parts, and how many of them a
    // repayment lowered, each by a part of one unit.
    final paid = <(String, String), (double, int)>{};
    // Of a purchase that several repaid on one day, any can be the last.
    final either = <(String, Set<String>)>[];
    void add(String code, String what, int minor) =>
        sums[(code, what)] = (sums[(code, what)] ?? 0) + minor;
    void behind(String code, String what, String id) =>
        (ids[(code, what)] ??= {}).add(id);

    void came(Model m, String code) {
      if (m.repays?.isOutgoing ?? false) return;
      if (waits(m)) return behind(code, 'unknown', m.id);
      if (m.originalCode != null && !m.realised) behind(code, 'guess', m.id);
      for (final (category, minor) in m.splits) {
        // Every category of these histories is one of expenses.
        final what = category == null ? 'in' : 'out';
        add(code, what, category == null ? minor : -minor);
        behind(code, what, m.id);
      }
    }

    void left(Model m, String code) {
      final cost = -m.minor;
      final backs = [
        for (final by in all)
          if (by.repays == m && by.isIncoming && by.day <= until) by,
      ];
      // Said in the month of the purchase, and where money came back.
      void unknown(Model it) {
        if (m.day <= until || backs.isNotEmpty) behind(code, 'unknown', it.id);
      }

      if (waits(m)) unknown(m);
      var back = 0;
      var isGuess = m.originalCode != null && !m.realised;
      final paying = <Model>[];
      for (final by in backs) {
        final from = codes[by.account]!;
        final worth = waits(by)
            ? null
            : from == code
            ? by.minor
            : tables.convert(by.minor, from, code, by.day);
        if (worth == null) {
          unknown(by);
          continue;
        }
        back += worth;
        isGuess |= from != code || by.originalCode != null && !by.realised;
        paying.add(by);
      }
      if (waits(m)) return;
      if (back > cost) {
        final day = paying.map((by) => by.day).reduce(max);
        add(code, 'in', back - cost);
        add(code, 'beyond', back - cost);
        either.add((
          code,
          {
            for (final by in paying)
              if (by.day == day) by.id,
          },
        ));
        said['beyond'] = said['beyond']! + 1;
      }
      if (m.day > until) return;
      final rest = max(0, cost - back);
      add(code, 'out', rest);
      add(code, 'back', min(cost, back));
      for (final (i, name) in forWhom(m).indexed) {
        if (name == null) continue;
        final (sum, parts) = paid[(code, name)] ?? (0, 0);
        paid[(code, name)] = (
          // Divided first: the product of two amounts may not fit.
          sum + -m.splits[i].$2 * (rest / cost),
          parts + (back > 0 ? 1 : 0),
        );
        behind(code, 'for $name', m.id);
      }
      behind(code, 'out', m.id);
      if (isGuess) behind(code, 'guess', m.id);
      if (m.isApart) {
        add(code, 'occasional', rest);
        behind(code, 'occasional', m.id);
        said['occasional'] = said['occasional']! + 1;
      }
    }

    var isRecorded = false;
    for (final m in all) {
      if (m.deleted || m.isLoan) continue;
      isRecorded |= m.moves().any((move) => move.day <= until);
      // What is not explained has its line in the month, in none of its sums.
      if (m.isAside) continue;
      final code = codes[m.account]!;
      for (final MapEntry(key: id, value: fee) in m.fees.entries) {
        if (fee.day > until) continue;
        final of = codes[fee.account]!;
        if (fee.follows &&
            tables.convert(fee.typed!, fee.code!, of, fee.day) == null) {
          behind(of, 'unknown', id);
          continue;
        }
        add(of, 'out', -fee.minor);
        behind(of, 'out', id);
        if (fee.follows) behind(of, 'guess', id);
        if (m.isApart) {
          add(of, 'occasional', -fee.minor);
          behind(of, 'occasional', id);
        }
      }
      if (m.kind == 'move') {
        final to = codes[m.to]!;
        if (to == code) continue;
        if (m.day <= until) add(code, 'to $to', m.minor);
        if ((m.arrivalDay ?? m.day) <= until) {
          add(to, 'from $code', m.received!);
        }
      } else if (m.sign < 0) {
        left(m, code);
      } else if (m.day <= until) {
        came(m, code);
      }
    }

    const month = Month(2026, 12);
    final read = await store.months
        .watch(first: month, last: month, until: d(until))
        .first;
    expect(read.recorded, isRecorded ? {month} : isEmpty, reason: why);
    // The days of the calendar add up to the month (`ENG-037` rule 1).
    final days = await store.months.watchDays(month, today: d(until)).first;
    for (final code in {...codes.values}) {
      var (moneyIn, moneyOut) = (0, 0);
      for (var day = month.first; day <= d(until); day = day.addDays(1)) {
        final one = days.on(day, Currency.of(code));
        moneyIn += one.moneyIn.minor;
        moneyOut += one.moneyOut.minor;
      }
      expect(
        (moneyIn, moneyOut),
        (sums[(code, 'in')] ?? 0, sums[(code, 'out')] ?? 0),
        reason: 'the days of $code $why',
      );
    }
    for (final code in {...codes.values}) {
      final one = read.results[(month, code)];
      int of(String what) => sums[(code, what)] ?? 0;
      expect(
        (
          one?.all.moneyIn.minor ?? 0,
          one?.all.moneyOut.minor ?? 0,
          one?.occasional.minor ?? 0,
          one?.paidBack.minor ?? 0,
          one?.beyond.minor ?? 0,
        ),
        (of('in'), of('out'), of('occasional'), of('back'), of('beyond')),
        reason: '$code $why',
      );
      expect(
        {
          for (final moved in one?.wentTo ?? const <MonthMoved>[])
            'to ${moved.other.code}': moved.money.minor,
          for (final moved in one?.cameFrom ?? const <MonthMoved>[])
            'from ${moved.other.code}': moved.money.minor,
        },
        {
          for (final MapEntry(key: (on, what), :value) in sums.entries)
            if (on == code && (what.contains('to ') || what.contains('from ')))
              what: value,
        },
        reason: '$code $why',
      );
      Future<Set<String?>> opened(
        MonthSide side, {
        bool isWithoutOccasional = false,
        String? personId,
      }) async => {
        for (final entry
            in (await store.entries
                    .watchFound(
                      EntryFilter(
                        figure: MonthFigure(
                          month: month,
                          until: d(until),
                          currency: Currency.of(code),
                          side: side,
                          isWithoutOccasional: isWithoutOccasional,
                          personId: personId,
                        ),
                      ),
                      limit: 100000,
                    )
                    .first)
                .entries)
          entry.id,
      };
      final named = await idsOfNames();
      final told = paidFor(one, {
        for (final MapEntry(key: name, value: id) in named.entries) id: name,
      }, Currency.of(code));
      expect(told.last.personId, isNull);
      expect(
        told.fold(0, (sum, one) => sum + one.paid.minor),
        of('out'),
        reason: 'the names and the rest, $code $why',
      );
      for (final MapEntry(key: name, value: id) in named.entries) {
        final (sum, parts) = paid[(code, name)] ?? (0, 0);
        expect(
          told.singleWhere((one) => one.personId == id).paid.minor,
          closeTo(sum, parts + 0.01),
          reason: 'for $name, $code $why',
        );
        expect(
          await opened(.paidFor, personId: id),
          ids[(code, 'for $name')] ?? isEmpty,
          reason: 'for $name, $code $why',
        );
        if (sum > 0) met['told for one'] = met['told for one']! + 1;
      }
      final out = ids[(code, 'out')] ?? const {};
      final occasional = ids[(code, 'occasional')] ?? const {};
      expect(await opened(.moneyOut), out, reason: '$code $why');
      expect(
        await opened(.moneyOut, isWithoutOccasional: true),
        out.difference(occasional),
        reason: '$code $why',
      );
      expect(await opened(.occasional), occasional, reason: '$code $why');
      expect(
        await opened(.unknown),
        ids[(code, 'unknown')] ?? isEmpty,
        reason: '$code $why',
      );
      final came = await opened(.moneyIn);
      final plain = ids[(code, 'in')] ?? const <String>{};
      final last = [
        for (final (on, some) in either)
          if (on == code) came.intersection(some),
      ];
      expect(last, everyElement(hasLength(1)), reason: '$code $why');
      expect(came, {
        ...plain,
        for (final one in last) ...one,
      }, reason: '$code $why');
      if (last.isEmpty) {
        expect(
          one?.estimated ?? 0,
          ids[(code, 'guess')]?.length ?? 0,
          reason: '$code $why',
        );
      }
    }
  }

  // The limits, by hand: for each line, what every week has.
  final starts = 1 + q.nextInt(7);
  // The first of December 2026 is a Tuesday.
  final firstWeek = 1 - (2 - starts) % 7;
  int weekOf(int day) => (day - firstWeek) ~/ 7;
  const weeks = 7;
  final plan = <LineKey, List<_Week>>{};
  final budgets = {
    'limit': 0, 'planned': 0, 'ended': 0, 'gone': 0, 'over': 0, //
    'carried': 0, 'taken': 0, 'price': 0, 'waiting': 0, 'back': 0,
  };

  Future<void> limit() async {
    void count(String what) => budgets[what] = budgets[what]! + 1;
    if (budgets['limit'] == 0) {
      await store.budgets.chooseCycle(
        .weekly(startDay: starts),
        changeAt(minute++),
      );
    }
    // Few lines, so that each changes often. One is on the fees, and one on
    // what has no category.
    final group = parentOf[categories[1]] ?? categories[1];
    final key = (
      categoryId: [
        categories[1],
        group,
        categories[3],
        feeCategory,
        none,
      ][q.nextInt(5)],
      currency: Currency.of(const ['EUR', 'EUR', 'TND', 'USD'][q.nextInt(4)]),
      span: q.nextInt(5) == 0 ? LimitSpan.year : LimitSpan.period,
    );
    final isYear = key.span == LimitSpan.year;
    final on = 1 + q.nextInt(22);
    final change = changeAt(minute++);
    final then = Change(at: change.at, today: d(on), newId: change.newId);
    final running = isYear ? 0 : weekOf(on);
    final from = running + (isYear ? 0 : q.nextInt(3));
    final day = isYear
        ? Day(2026, 1, 1)
        : d(1).addDays(firstWeek - 1 + 7 * from);
    log.add('limit $key from $day on $on');
    final line = plan[key] ??= List.filled(weeks, const _Week());
    if (q.nextInt(6) == 0) {
      count('ended');
      final before = await store.budgets.limitsOf(key);
      final left = await store.budgets.end(key, from: day, change: then);
      if (before.all.isNotEmpty && q.nextInt(3) == 0) {
        count('back');
        await store.budgets.putBack(key, before, then, left: left);
        return;
      }
      for (var week = from; week < weeks; week++) {
        line[week] = line[week].having(minor: () => null);
      }
      if (line.every((week) => week.minor == null)) {
        count('gone');
        plan.remove(key);
      }
      return;
    }
    count('limit');
    if (from > running) count('planned');
    final minor = 1 + q.nextInt(150000);
    final basis = CountBasis.values[q.nextInt(2)];
    final carry = isYear ? CarryOver.none : CarryOver.values[q.nextInt(3)];
    final isNew = line[from].minor == null;
    // What is not said stays as it was, later too.
    final isAmountSaid = isNew || q.nextInt(4) != 0;
    final (isBasisSaid, isCarrySaid) = (q.nextInt(4) != 0, q.nextInt(4) != 0);
    await store.budgets.save(
      key,
      amount: isAmountSaid ? Money(minor, key.currency) : null,
      from: day,
      basis: isBasisSaid ? basis : null,
      carry: isCarrySaid ? carry : null,
      change: then,
    );
    for (var week = from; week < weeks; week++) {
      if (isAmountSaid) line[week] = line[week].having(minor: () => minor);
      if (isBasisSaid) line[week] = line[week].having(basis: basis);
    }
    if (!isCarrySaid) return;
    // Nothing comes in where there was no limit just before.
    final isAlone = from == 0 || line[from - 1].minor == null;
    for (var week = isNew && isAlone ? from : from + 1; week < weeks; week++) {
      line[week] = line[week].having(carry: carry);
    }
  }

  /// Every line in one week, purchase after purchase. What is shared between
  /// the parts of one is told to a few cents: their sum is the one that counts.
  Future<void> budgetHolds() async {
    final today = 1 + q.nextInt(22);
    final on = 1 + q.nextInt(today);
    final isWithout = q.nextInt(3) == 0;
    final why = 'budget of $on on $today, seed $seed after ${log.last}';
    final budget = await store.budgets
        .watch(on: d(on), today: d(today), isWithoutOccasional: isWithout)
        .first;

    ({int spent, int slack, Set<String> waiting}) spent(
      LineKey key,
      CountBasis basis,
      bool Function(int) isIn,
    ) {
      final code = key.currency.code;
      final within = {
        key.categoryId,
        for (final MapEntry(key: id, value: parent) in parentOf.entries)
          if (parent == key.categoryId) id,
      };
      var (sum, slack) = (0, 0);
      final waiting = <String>{};
      for (final m in all) {
        if (m.deleted || m.isAside || isWithout && m.isApart) continue;
        for (final MapEntry(key: id, value: fee) in m.fees.entries) {
          if (!isIn(fee.day) || !within.contains(feeCategory)) continue;
          final isPriced = basis == .originalAmount && fee.code != null;
          if ((isPriced ? fee.code : codes[fee.account]) != code) continue;
          sum -= isPriced ? fee.typed! : fee.minor;
          if (!isPriced &&
              fee.follows &&
              tables.convert(fee.typed!, fee.code!, code, fee.day) == null) {
            waiting.add(id);
          }
        }
        if (m.kind != 'pay' || !isIn(m.day)) continue;
        if (m.isIncoming && (m.repays?.isOutgoing ?? false)) continue;
        final mine = [
          for (final (i, (category, _)) in m.splits.indexed)
            if (within.contains(category ?? none))
              // Without a category, only what left is an expense.
              if ((category ?? none) != none || m.sign < 0) i,
        ];
        if (mine.isEmpty) continue;
        final isPriced = basis == .originalAmount && m.originalCode != null;
        final own = codes[m.account]!;
        if ((isPriced ? m.originalCode : own) != code) continue;
        if (isPriced) budgets['price'] = budgets['price']! + 1;
        final backs = [
          for (final by in all)
            if (m.sign < 0 &&
                by.repays == m &&
                by.isIncoming &&
                by.day <= today)
              by,
        ];
        var back = 0;
        for (final by in backs) {
          final from = codes[by.account]!;
          final worth = waits(by)
              ? null
              : from == own
              ? by.minor
              : tables.convert(by.minor, from, own, by.day);
          worth == null ? waiting.add(by.id) : back += worth;
        }
        if (waits(m) && (!isPriced || backs.isNotEmpty)) waiting.add(m.id);
        final whole = isPriced ? m.originalMinor! : m.minor;
        final shares = [
          for (final i in mine)
            if (!isPriced)
              m.splits[i].$2
            else if (m.splits.length == 1)
              whole
            else if (m.typed.isNotEmpty)
              m.typed[i]
            else if (m.minor == 0)
              whole / m.splits.length
            else
              whole * m.splits[i].$2 / m.minor,
        ].fold<num>(0, (sum, one) => sum + one);
        final kept = m.minor == 0 || back == 0
            ? 1.0
            : max(0, -m.minor - back) / -m.minor;
        sum -= (shares * kept).round();
        final isExact =
            (m.splits.length == 1 || !isPriced || m.typed.isNotEmpty) &&
            (kept == 1 || kept == 0 || m.splits.length == 1 && !isPriced);
        // A cent of the account can be many of the price.
        if (!isExact) {
          slack +=
              mine.length +
              (isPriced && m.minor != 0 ? (whole / m.minor).abs().ceil() : 1) *
                  mine.length;
        }
      }
      return (spent: sum, slack: slack, waiting: waiting);
    }

    final read = {for (final line in budget.lines) line.key: line.state};
    expect(read.keys.toSet(), {
      for (final MapEntry(:key, value: line) in plan.entries)
        if (line[key.span == .year ? 0 : weekOf(on)].minor != null) key,
    }, reason: why);
    // A limit of the year rests on no period.
    expect(
      budget.isCycleFree,
      plan.keys.every((key) => key.span == LimitSpan.year),
      reason: why,
    );
    for (final MapEntry(:key, value: state) in read.entries) {
      final line = plan[key]!;
      final isYear = key.span == LimitSpan.year;
      final week = isYear ? 0 : weekOf(on);
      final now = spent(
        key,
        line[week].basis,
        (day) => day <= today && (isYear || weekOf(day) == week),
      );
      var (carried, slack) = (0, 0);
      final waiting = <String>{};
      for (var before = 0; !isYear && before < week; before++) {
        final carry = line[before + 1].carry;
        final limit = line[before].minor;
        if (limit == null || carry == .none) {
          (carried, slack) = (0, 0);
          waiting.clear();
          continue;
        }
        final then = spent(
          key,
          line[before].basis,
          (day) => day <= today && weekOf(day) == before,
        );
        carried += limit - then.spent;
        slack += then.slack;
        waiting.addAll(then.waiting);
        if (carry == .carrySurplus) carried = max(0, carried);
      }
      final of = '$key $why';
      expect(state.limit.minor, line[week].minor, reason: of);
      expect(state.spent.minor, closeTo(now.spent, now.slack), reason: of);
      expect(state.carried.minor, closeTo(carried, slack), reason: of);
      expect(state.withoutRate, {...waiting, ...now.waiting}, reason: of);
      final remaining = line[week].minor! + carried - now.spent;
      if (remaining.abs() > slack + now.slack) {
        expect(state.pace.state == .over, remaining < 0, reason: of);
      }
      void count(String what) => budgets[what] = budgets[what]! + 1;
      if (remaining < 0) count('over');
      if (carried > 0) count('carried');
      if (carried < 0) count('taken');
      if (state.withoutRate.isNotEmpty) count('waiting');
    }
  }

  // The files that are in, and the lines that an undo gave back.
  final files = <({String id, String account, List<Shown> shown})>[];
  final dropped = <(String, StatementLine)>[];
  final completed = <String>{};
  final aliased = <String>{};
  // How often each kind of line was met.
  var serial = 0;
  final offered = <(String, int)>{};

  /// What teaches the app a category, counted entry by entry: of each word, and
  /// of each payee.
  ({WordHits words, WordHits payees}) taught() {
    final (words, payees) = (
      <String, Map<String, int>>{},
      <String, Map<String, int>>{},
    );
    void add(WordHits to, String key, String id) =>
        (to[key] ??= {}).update(id, (n) => n + 1, ifAbsent: () => 1);
    for (final m in all) {
      if (m.deleted || m.kind != 'pay' || guessed.contains(m.id)) continue;
      if (m.isFromCount || m.isUnexplained) continue;
      for (final (id, _) in m.splits) {
        if (id == null || !isChosen(id)) continue;
        if (m.payee case final payee?) add(payees, payee, id);
        final text = texts[m.id] ?? m.payee;
        if (text != null) {
          categoryWords(text).forEach((one) => add(words, one, id));
        }
      }
    }
    return (words: words, payees: payees);
  }

  /// The category that a line with [text] is to be given.
  String? guess(
    String text,
    String? payee,
    ({WordHits words, WordHits payees}) by, {
    required bool isIncome,
  }) {
    // All that is played is an expense, and money that came in is none.
    if (isIncome) return null;
    if (usual[payee] case final id?) {
      met['usual'] = met['usual']! + 1;
      return id;
    }
    final known = by.payees[payee] ?? const {};
    final all = known.values.fold(0, (sum, n) => sum + n);
    for (final MapEntry(key: id, value: n) in known.entries) {
      if (all >= 2 && n * 10 >= all * 7) {
        met['learned'] = met['learned']! + 1;
        return id;
      }
    }
    final answer = askWords(
      categoryWords(text),
      labels: by.words,
      starter: {
        'STEG': {energy},
      },
    );
    if (!answer.isSure) return null;
    met[answer.source.name] = met[answer.source.name]! + 1;
    return answer.choices.first.categoryId;
  }

  /// What a part says of its category: which one, who put it there, and when
  /// the user agreed. A usual one is never one of those the user chooses.
  (String?, String, int?) saidOf(Model m, int part) {
    final id = m.splits[part].$1;
    if (id == null) return (null, 'nobody', null);
    if (!isChosen(id)) return (id, 'payee', null);
    if (guessed.contains(m.id)) return (id, 'app', null);
    return agreed[m.id] == null
        ? (id, 'user', null)
        : (id, 'app', agreed[m.id]);
  }

  bool isWaitingFor(Model m) =>
      !m.deleted &&
      m.kind == 'pay' &&
      saidOf(m, 0).$2 == 'app' &&
      agreed[m.id] == null;

  /// What the user says of what the app found, and what they take back.
  final answers =
      <
        ({
          Categorisation done,
          List<
            ({
              Model m,
              int part,
              int edits,
              (String?, String, int?) before,
              (String?, String, int?) after,
            })
          >
          parts,
          (String, String?, String)? usual,
        })
      >[];
  Future<void> answer() async {
    final groups = <(String?, String, String), List<Model>>{};
    for (final m in all.where(isWaitingFor)) {
      final label = m.payee == null ? cleanLabel(texts[m.id]!) : '';
      (groups[(m.payee, label, m.splits.single.$1!)] ??= []).add(m);
    }
    final waiting = {
      for (final guess in await store.guesses.watch().first)
        (guess.payee, guess.payee == null ? guess.label : '', guess.categoryId):
            guess,
    };
    expect(
      waiting.map((key, guess) => MapEntry(key, guess.count)),
      groups.map((key, list) => MapEntry(key, list.length)),
      reason: 'what waits, seed $seed ${log.last}',
    );
    final chance = v.nextInt(8);
    if (chance < 3 && waiting.isNotEmpty) {
      final key = groups.keys.elementAt(v.nextInt(groups.length));
      final (guess, list) = (waiting[key]!, groups[key]!);
      final before = [for (final m in list) saidOf(m, 0)];
      final Categorisation done;
      if (v.nextBool()) {
        log.add('agree $key');
        // Half of the time in the form of each, where nothing is undone.
        if (minute.isEven && !list.any(isHeld)) {
          met['agreed in a form'] = met['agreed in a form']! + 1;
          for (final m in list) {
            final seen = (await store.entries.read(m.id))! as Payment;
            final part = seen.splits.single;
            guessed.remove(m.id);
            agreed[m.id] = minute;
            await store.entries.save([
              Payment(
                id: seen.id,
                accountId: seen.accountId,
                day: seen.day,
                amount: seen.amount,
                splits: [
                  Split(
                    amount: part.amount,
                    original: part.original,
                    categoryId: part.categoryId,
                    person: part.person,
                    memo: part.memo,
                    source: part.source,
                    confidence: part.confidence,
                    evidence: part.evidence,
                    isConfirmed: true,
                  ),
                ],
                payee: seen.payee,
                rawText: seen.rawText,
                occurredAt: seen.occurredAt,
                status: seen.status,
                source: seen.source,
                foreign: seen.foreign,
                fees: seen.fees,
                feeOfId: seen.feeOfId,
                cover: seen.cover,
                country: seen.country,
                note: seen.note,
                tags: seen.tags,
                isExpectedBack: seen.isExpectedBack,
                isOccasional: seen.isOccasional,
                event: seen.event,
                expiresOn: seen.expiresOn,
              ),
            ], changeAt(minute++));
          }
          return;
        }
        met['agreed'] = met['agreed']! + 1;
        for (final m in list) {
          guessed.remove(m.id);
          agreed[m.id] = minute;
        }
        done = await store.guesses.confirm(guess, changeAt(minute++));
      } else {
        final id = categories[v.nextInt(2) * 3 + v.nextInt(2)];
        log.add('correct $key $id');
        met['corrected'] = met['corrected']! + 1;
        final held = list.any(isHeld);
        await refused(
          held,
          () => store.guesses.correct(guess, id, changeAt(minute++)),
        );
        done = await store.guesses.correct(
          guess,
          id,
          changeAt(minute++),
          evenReconciled: held,
        );
        for (final m in list) {
          guessed.remove(m.id);
          m.splits = [(id, m.splits.single.$2)];
        }
      }
      answers.add((
        done: done,
        parts: [
          for (final (i, m) in list.indexed)
            (
              m: m,
              part: 0,
              edits: m.edits,
              before: before[i],
              after: saidOf(m, 0),
            ),
        ],
        usual: null,
      ));
    } else if (chance == 3) {
      final payees = await store.payees.watch().first;
      if (payees.isEmpty) return;
      // Files name the first two.
      final payee = payees[v.nextInt(min(payees.length, v.nextBool() ? 2 : 9))];
      final id = categories[v.nextBool() ? 2 : 5];
      log.add('always ${payee.name} $id');
      met['always'] = met['always']! + 1;
      final bare = [
        for (final m in all)
          if (!m.deleted && m.kind == 'pay' && m.payee == payee.name)
            if ((m.minor == 0 ? m.originalMinor! : m.minor) < 0)
              for (final (i, (category, _)) in m.splits.indexed)
                if (category == null) (m, i),
      ];
      final held = bare.any((one) => isHeld(one.$1));
      Future<Categorisation> say({bool evenReconciled = false}) =>
          store.guesses.always(
            payee.id,
            id,
            changeAt(minute++),
            evenReconciled: evenReconciled,
          );
      await refused(held, say);
      final done = await say(evenReconciled: held);
      expect(done.count, bare.length, reason: log.last);
      met['filled'] = met['filled']! + bare.length;
      for (final (m, i) in bare) {
        m.splits = [...m.splits]..[i] = (id, m.splits[i].$2);
      }
      answers.add((
        done: done,
        parts: [
          for (final (m, i) in bare)
            (
              m: m,
              part: i,
              edits: m.edits,
              before: (null, 'nobody', null),
              after: saidOf(m, i),
            ),
        ],
        usual: (payee.name, usual[payee.name], id),
      ));
      usual[payee.name] = id;
    } else if (chance == 4) {
      final payees = await store.payees.watch().first;
      if (payees.isEmpty) return;
      final payee = payees[v.nextInt(payees.length)];
      final id = categories[v.nextInt(6)];
      var times = 0;
      for (final m in all) {
        if (m.deleted || m.kind != 'pay' || m.payee != payee.name) continue;
        if (m.isFromCount) continue;
        for (var i = 0; i < m.splits.length; i++) {
          if (saidOf(m, i) == (id, 'user', null)) times++;
        }
      }
      expect(
        await store.guesses.asksAlways(payee.id, id),
        times >= 2 &&
            usual[payee.name] != id &&
            !declined.contains((payee.name, id)),
        reason: 'always ${payee.name} $id, $times, seed $seed',
      );
      if (v.nextInt(4) == 0) {
        await store.guesses.decline(payee.id, id, changeAt(minute++));
        declined.add((payee.name, id));
      }
    } else if (answers.isNotEmpty) {
      final one = answers.removeAt(v.nextInt(answers.length));
      bool isAsSaid(int i) {
        final (:m, :part, :edits, before: _, :after) = one.parts[i];
        return m.edits == edits && saidOf(m, part) == after;
      }

      // A side of a transfer shows no part. A part of an entry that was saved
      // since may say the same again, and only the store knows which it is.
      if (one.parts.any(
        (was) =>
            was.m.kind != 'pay' ||
            was.m.edits != was.edits &&
                [for (var i = 0; i < was.m.splits.length; i++) saidOf(was.m, i)]
                    .contains(was.after),
      )) {
        return;
      }
      log.add('take back ${one.parts.length} parts');
      met['taken back'] = met['taken back']! + 1;
      await store.guesses.undo(one.done, changeAt(minute++));
      final hits = [
        for (var i = 0; i < one.parts.length; i++)
          if (isAsSaid(i)) one.parts[i],
      ];
      for (final (:m, :part, edits: _, :before, after: _) in hits) {
        m.splits = [...m.splits]..[part] = (before.$1, m.splits[part].$2);
        if (before.$2 == 'app') {
          agreed.remove(m.id);
          guessed.add(m.id);
        }
      }
      if (one.usual case (final name, final before, final after)
          when usual[name] == after) {
        if (before == null) {
          usual.remove(name);
        } else {
          usual[name] = before;
        }
      }
    }
  }

  /// What could be the other side of a line of [a], and nothing else.
  bool isAlone(Model m, String a, [String? like]) =>
      !m.deleted &&
      m.kind == 'pay' &&
      !m.isAside &&
      m.account != a &&
      codes[m.account] == codes[like ?? a] &&
      m.fees.isEmpty &&
      m.originalCode == null &&
      m.cover == null &&
      !m.isExpected &&
      !m.isOccasional &&
      m.isIn == null &&
      !m.isFromCount &&
      // The purchase that is gone leaves the money free, and so does the
      // repayment.
      (m.repays?.deleted ?? true) &&
      !all.any((one) => one.repays == m && !one.deleted);

  /// Makes one transfer of [m] and of the row [id] that [line] became on [a].
  Model join(Model m, String id, StatementLine line, String a, String file) {
    final other = Model(id, 'pay')..line = line;
    // The transfer has the words of the entry: a bank gives none.
    final said = (note: m.note, tags: m.tags);
    m
      ..twin = Twin(
        m.id,
        other,
        file,
        m.line,
        m.splits,
        words: (own: said, other: (note: null, tags: {}), both: said),
      )
      ..kind = 'move'
      ..line = line
      ..splits = [];
    final day = line.day.day;
    if (m.minor < 0) {
      m
        ..to = a
        ..arrivalDay = day == m.day ? null : day
        ..minor = -m.minor
        ..received = m.minor;
    } else {
      m
        ..id = id
        ..to = m.account
        ..account = a
        ..arrivalDay = day == m.day ? null : m.day
        ..day = day
        ..received = m.minor
        ..heldIn = m.heldOut
        ..heldOut = false;
    }
    return other;
  }

  /// Two payments again.
  void part(Model m) {
    final twin = m.twin!;
    final other = twin.other;
    final (out, into) = m.id == twin.row ? (m, other) : (other, m);
    final (from, day, sent, held) = (m.account, m.day, m.minor, m.heldOut);
    final (to, arrival) = (m.to!, m.arrivalDay ?? m.day);
    final (received, heldIn, fees) = (m.received!, m.heldIn, m.fees);
    final until = m.until;
    other
      ..kind = 'pay'
      ..note = m.note
      ..tags = m.tags
      ..deleted = m.deleted;
    final (:own, other: theirs, :both) = twin.words;
    if (m.note == both.note) {
      m.note = own.note;
      other.note = theirs.note;
    }
    if (_same(m.tags, both.tags)) {
      m.tags = own.tags;
      other.tags = theirs.tags;
    }
    m
      ..id = twin.row
      ..kind = 'pay'
      ..twin = null
      ..line = twin.line
      ..splits = twin.splits
      ..to = null
      ..received = null
      ..arrivalDay = null
      ..heldIn = false;
    out
      ..account = from
      ..day = day
      ..minor = -sent
      ..until = null
      ..heldOut = held
      ..fees = fees;
    into
      ..account = to
      ..day = arrival
      ..minor = received
      ..until = until
      ..heldOut = heldIn
      ..fees = {}
      // It may have been the expense before it was turned round.
      ..event = null;
    whom.remove(into.id);
    if (twin.file != '') other.splits = [(other.guess, other.minor)];
    all.add(other);
    for (final file in files) {
      for (final one in file.shown) {
        if (one.row == other.id) one.m = other;
      }
    }
    met['part'] = met['part']! + 1;
    if (m.deleted) met['gone'] = met['gone']! + 1;
    if (held || heldIn) met['confirmed'] = met['confirmed']! + 1;
  }

  /// The parts of a row, shown or not, whose shares are those of [m].
  Future<void> readParts(Model m) async {
    final rows = await db
        .customSelect(
          'SELECT category_id AS c, amount_minor AS m FROM transaction_split '
          'WHERE transaction_id = ? AND deleted_at IS NULL ORDER BY sort_order',
          variables: [Variable(m.id)],
        )
        .get();
    final now = [
      for (final row in rows)
        (row.readNullable<String>('c'), row.read<int>('m')),
    ];
    final whole = m.splits.fold(0, (sum, part) => sum + part.$2);
    expect(now, hasLength(m.splits.length), reason: log.last);
    for (final (i, (category, minor)) in m.splits.indexed) {
      expect(now[i].$1, category, reason: log.last);
      expect(
        (now[i].$2 - m.minor * minor / whole).abs(),
        lessThan(1),
        reason: log.last,
      );
    }
    expect(now.fold(0, (sum, part) => sum + part.$2), m.minor);
    if (whole == m.minor) expect(now, m.splits, reason: log.last);
    m.splits = now;
  }

  /// One transfer of two payments that are there.
  void tie(Model m, Twin twin, Words words) {
    final other = twin.other;
    final (out, into) = m.minor < 0 ? (m, other) : (other, m);
    final (id, from, day, sent) = (out.id, out.account, out.day, -out.minor);
    final (to, arrival, received) = (into.account, into.day, into.minor);
    final (heldOut, heldIn, fees) = (out.heldOut, into.heldOut, out.fees);
    final until = into.until;
    m
      ..twin = twin
      ..id = id
      ..kind = 'move'
      // It has a line of its own: a file completes its sides, not it.
      ..line = StatementLine(
        line: 0,
        day: d(1),
        amount: money(1, codes[from]!),
        label: '',
      )
      ..splits = []
      ..account = from
      ..to = to
      ..day = day
      ..arrivalDay = arrival == day ? null : arrival
      ..minor = sent
      ..received = received
      ..heldOut = heldOut
      ..heldIn = heldIn
      ..fees = fees
      ..until = until
      ..note = words.note
      ..tags = words.tags;
    other.kind = 'move';
    all.remove(other);
    for (final file in files) {
      for (final one in file.shown) {
        if (one.m == other) one.m = m;
      }
    }
    sayable = null;
  }

  // The outgoing and the incoming row of what the user said is not one.
  final notOne = <(String, String)>{};

  /// What may be one transfer: every pair that is proposed fits, no entry is in
  /// two, and what fits and is not proposed has an entry in one as near.
  Future<List<ProposedTransfer>> pairsHold() async {
    final late = {
      for (final row
          in await db
              .customSelect('SELECT id FROM "transaction" WHERE is_history = 1')
              .get())
        row.read<String>('id'),
    };
    final near = <(String, String), int>{};
    final (outs, ins) = (<Model>[], <Model>[]);
    for (final m in all) {
      if (m.minor == 0 || late.contains(m.id) || !isAlone(m, '', m.account)) {
        continue;
      }
      (m.minor < 0 ? outs : ins).add(m);
    }
    for (final out in outs) {
      for (final into in ins) {
        final days = (out.day - into.day).abs();
        if (out.minor != -into.minor || days > 3) continue;
        if (out.account == into.account) continue;
        if (codes[out.account] != codes[into.account]) continue;
        if (notOne.contains((out.id, into.id))) continue;
        near[(out.id, into.id)] = days;
      }
    }
    final told = await store.transfers.watchProposed().first;
    final why = 'seed $seed ${log.last}';
    final days = <String, int>{};
    for (final (:outgoing, :incoming) in told) {
      final key = (outgoing.id!, incoming.id!);
      expect(near.keys, contains(key), reason: why);
      for (final id in [key.$1, key.$2]) {
        expect(days, isNot(contains(id)), reason: why);
        days[id] = near[key]!;
      }
    }
    for (final MapEntry(key: (out, into), value: far) in near.entries) {
      expect(
        min(days[out] ?? 99, days[into] ?? 99),
        lessThanOrEqualTo(far),
        reason: why,
      );
    }
    return told;
  }

  /// The user writes down the other side of what is there, says what two
  /// entries are, or that a transfer is two payments, and may think again.
  Future<void> pair() async {
    final alone = [
      for (final m in all)
        if (isAlone(m, '', m.account)) m,
    ];
    if (alone.isNotEmpty && p.nextInt(3) == 0) {
      final m = alone[p.nextInt(alone.length)];
      final a = accounts.firstWhere(
        (a) => a != m.account && codes[a] == codes[m.account],
        orElse: () => '',
      );
      if (a == '') return;
      final day = max(1, min(22, m.day + p.nextInt(7) - 3));
      final note = notes[p.nextInt(notes.length)];
      final tags = {for (var i = p.nextInt(3); i > 0; i--) 't${p.nextInt(4)}'};
      log.add('other side of ${m.id} on $a d$day');
      final entry = Payment(
        accountId: a,
        day: d(day),
        amount: money(-m.minor, codes[a]!),
        splits: [Split(amount: money(-m.minor, codes[a]!))],
        note: note,
        tags: tags,
      );
      final asked = await store.counts.explainedBy(entry);
      final id = (await store.entries.save([entry], changeAt(minute++))).single;
      final other = Model(id, 'pay')
        ..account = a
        ..day = day
        ..minor = -m.minor
        ..splits = [(null, -m.minor)]
        ..note = note
        ..tags = tags
        ..edits = 1;
      all.add(other);
      await hold(other, asked, isNew: true);
    }
    final told = await pairsHold();
    final isUndone = p.nextInt(3) == 0;
    Model modelOf(Payment one) => all.singleWhere((m) => m.id == one.id);
    if (told.isNotEmpty && p.nextInt(2) == 0) {
      final two = told[p.nextInt(told.length)];
      final (m, other) = (modelOf(two.outgoing), modelOf(two.incoming));
      if (p.nextInt(4) == 0) {
        log.add('not one ${m.id} ${other.id}, $isUndone');
        met['not one'] = met['not one']! + 1;
        await store.transfers.decline(two, changeAt(minute++));
        if (isUndone) {
          met['not one, and undone'] = met['not one, and undone']! + 1;
          await store.transfers.forget(two, changeAt(minute++));
        } else {
          notOne.add((m.id, other.id));
        }
        return;
      }
      log.add('one ${m.id} ${other.id}, $isUndone');
      met['one transfer'] = met['one transfer']! + 1;
      expect(
        await store.transfers.join(
          two,
          changeAt(minute++),
          evenReconciled: true,
        ),
        isTrue,
      );
      final said = {?m.note, ?other.note};
      if (said.length > 1) {
        met['one, with two notes'] = met['one, with two notes']! + 1;
      }
      final both = (
        note: said.isEmpty ? null : said.join('\n'),
        tags: {...m.tags, ...other.tags},
      );
      tie(
        m,
        Twin(
          m.id,
          other,
          '',
          m.line,
          m.splits,
          words: (
            own: (note: m.note, tags: m.tags),
            other: (note: other.note, tags: other.tags),
            both: both,
          ),
        ),
        both,
      );
      if (!isUndone) return;
      met['one, and undone'] = met['one, and undone']! + 1;
      await store.transfers.part(m.id, changeAt(minute++), isUndo: true);
      part(m);
      await readParts(m);
      await readParts(other);
      return;
    }
    final joined = [
      for (final m in all)
        if (!m.deleted && m.twin != null) m,
    ];
    if (joined.isEmpty || p.nextInt(4) > 0) return;
    final m = joined[p.nextInt(joined.length)];
    final twin = m.twin!;
    log.add('two again ${m.id}, $isUndone');
    met['two again'] = met['two again']! + 1;
    final words = (note: m.note, tags: m.tags);
    final names = {...whom};
    final events = (m.event, twin.other.event);
    final done = await store.transfers.part(
      m.id,
      changeAt(minute++),
      evenReconciled: true,
    );
    part(m);
    await readParts(m);
    await readParts(twin.other);
    if (isUndone) {
      met['two again, and undone'] = met['two again, and undone']! + 1;
      expect(
        await store.transfers.joinAgain(done!, changeAt(minute++)),
        isTrue,
      );
      twin
        ..splits = m.splits
        ..line = m.line;
      tie(m, twin, words);
      // What the one that is money in lost comes back with the transfer.
      whom.addAll(names);
      m.event = events.$1;
      twin.other.event = events.$2;
      return;
    }
    notOne.add(m.minor < 0 ? (m.id, twin.other.id) : (twin.other.id, m.id));
  }

  /// A file of a bank: lines of what is there, of what is not, and some that an
  /// earlier file had.
  Future<void> bring() async {
    for (final payee in await store.payees.watch().first) {
      if (!{'p0', 'p1'}.contains(payee.name) || !aliased.add(payee.name)) {
        continue;
      }
      await store.payees.claim(
        payee.id,
        'NOM ${payee.name}',
        changeAt(minute++),
      );
    }
    final a = accounts[t.nextInt(accounts.length)];
    StatementLine line(int day, int minor, String label, [Money? original]) =>
        StatementLine(
          line: 1,
          day: d(day),
          amount: money(minor, codes[a]!),
          label: label,
          original: original,
        );

    /// The line of a row: what it holds, or what the bank took at last.
    StatementLine of(
      int day,
      int minor,
      String label,
      String? code,
      int? typed, {
      required bool realised,
    }) {
      final isOpen = code != null && !realised;
      final taken = (typed ?? minor).sign * (1 + t.nextInt(90000));
      return line(
        max(1, min(22, day + t.nextInt(5) - 1)),
        isOpen ? taken : minor,
        label,
        isOpen ? money(typed!, code) : null,
      );
    }

    final there = <Shown>[
      for (final m in all)
        if (!m.deleted) ...[
          if (m.account == a && m.line == null && !completed.contains(m.id))
            Shown(
              of(
                m.day,
                m.kind == 'pay' ? m.own : -m.minor,
                aliased.contains(m.payee)
                    ? 'CB NOM ${m.payee} 12/12'
                    : m.splits.any((part) => part.$1 == categories[3])
                    ? 'CB LIVRES 12/12'
                    : 'FILE',
                m.originalCode,
                m.originalMinor,
                realised: m.realised,
              ),
              m,
            ),
          // Its own bank speaks after the other one made a transfer of it.
          if (m.twin case final twin?
              when twin.line == null && !completed.contains(twin.row))
            if (m.id == twin.row && m.account == a)
              Shown(line(m.day, -m.minor, 'FILE'), m)
            else if (m.id != twin.row && m.to == a)
              Shown(line(m.arrivalDay ?? m.day, m.received!, 'FILE'), m),
          for (final MapEntry(key: id, value: fee) in m.fees.entries)
            if (fee.account == a && !completed.contains(id))
              Shown(
                of(
                  m.day,
                  fee.minor,
                  'FILE',
                  fee.code,
                  fee.typed,
                  realised: fee.realised,
                ),
                m,
                fee: id,
              ),
        ],
    ]..shuffle(t);
    // The bank wrote it otherwise since: a second import on the same entry.
    final twice = [
      for (final m in all)
        if (!m.deleted && m.account == a && m.kind == 'pay' && m.line != null)
          if (m.line!.day == d(m.day) && m.line!.amount.minor == m.own)
            Shown(line(m.day, m.own, 'AUTRE ${++serial}'), m),
    ]..shuffle(t);
    final pairs = [
      for (final one in there)
        if (one.fee == null && one.m.twin != null) one,
    ];
    if (pairs.isNotEmpty && u.nextBool()) {
      there
        ..remove(pairs.first)
        ..insert(0, pairs.first);
    }
    final asked = [...there.take(t.nextInt(4)), ...twice.take(t.nextInt(2))];
    met['twice'] = met['twice']! + asked.where(twice.contains).length;
    final again = [
      for (final m in all)
        if (m.account == a && m.kind == 'pay' && m.line != null)
          if (!asked.any((one) => one.m == m)) m.line!,
    ]..shuffle(t);
    final sides = [
      for (final m in all)
        if (isAlone(m, a)) m,
    ]..shuffle(u);
    final fresh = [
      for (final (account, one) in dropped)
        if (account == a) one,
      for (final m in sides.take(u.nextInt(3)))
        // Typed on both accounts already, the line is one of them.
        if (!all.any((one) => one.account == a && one.minor == -m.minor) &&
            offered.add((a, m.minor)))
          line(
            max(1, min(22, m.day + u.nextInt(7) - 3)),
            -m.minor,
            'VIR ${++serial}',
          ),
      for (var i = t.nextInt(4); i > 0; i--)
        line(
          1 + t.nextInt(22),
          (t.nextInt(3) == 0 ? 1 : -1) * (2000000 + 7 * ++serial),
          t.nextInt(4) == 0
              ? 'RETRAIT DAB'
              : switch (w.nextInt(4)) {
                  0 when aliased.isNotEmpty =>
                    'CB NOM ${aliased.elementAt(w.nextInt(aliased.length))} 11/12',
                  1 || 2 => 'CB LIVRES',
                  3 when v.nextBool() => 'STEG',
                  _ => 'FILE',
                },
        ),
    ];
    final lines = [
      for (final one in asked) one.line,
      ...again.take(t.nextInt(3)),
      ...fresh,
    ]..shuffle(t);
    if (lines.isEmpty) return;
    log.add('import $a ${[for (final one in lines) (one.day, one.amount)]}');
    final purse = accounts.indexed
        .where(
          (one) => one.$1.isOdd && one.$2 != a && codes[one.$2] == codes[a],
        )
        .map((one) => one.$2)
        .firstOrNull;
    final isLeftOut = <StatementLine>{};
    final chosen = <ChosenLine>[];
    final named = <String>{};
    for (final seen in await store.imports.judge(a, lines)) {
      final one = asked.where((one) => one.line == seen.line).firstOrNull;
      final why = 'seed $seed ${seen.line.day} ${seen.line.amount} ${log.last}';
      final LineChoice? choice;
      switch (seen) {
        case KnownLine():
          met['known'] = met['known']! + 1;
          // Two entries may be so alike that the bank writes them as one.
          expect(
            [for (final line in again) _written(line)],
            contains(_written(seen.line)),
            reason: why,
          );
          choice = null;
        case MergeLine(:final entry):
          met['merge'] = met['merge']! + 1;
          expect(entry.id, one?.row, reason: why);
          choice = CompleteEntry(entry.id);
        case AskLine(:final entries):
          met['ask'] = met['ask']! + 1;
          if (one == null) {
            // A new line of a shop where a purchase still waits for its rate.
            for (final entry in entries) {
              // Or the other side of a payment that the user wrote down, of a
              // line that is back since its file was taken back.
              if (entry.amount == seen.line.amount) continue;
              final m = all.singleWhere((m) => m.id == entry.id);
              // Or it has one, and the bank may have taken a little more.
              if (m.minor != 0 && !m.realised) {
                final minor = seen.line.amount.minor;
                expect(
                  (m.minor - minor).abs() * 10,
                  lessThanOrEqualTo(minor.abs()),
                  reason: why,
                );
              } else {
                expect(m.minor, 0, reason: why);
              }
              expect(m.originalCode, isNotNull, reason: why);
              final label = seen.line.label;
              expect(
                label.contains('NOM ${m.payee}') ||
                    '${categoryWords(label)}' ==
                        '${categoryWords(texts[m.id] ?? '')}',
                isTrue,
                reason: why,
              );
            }
            choice = const CreateEntry();
            break;
          }
          final id = one.row;
          expect([for (final e in entries) e.id], contains(id), reason: why);
          choice = CompleteEntry(id);
        case NewLine(:final isWithdrawal, :final peerId):
          met['new'] = met['new']! + 1;
          expect(fresh, contains(seen.line), reason: why);
          final fits = [
            for (final m in sides)
              if (m.minor == -seen.line.amount.minor &&
                  (m.day - seen.line.day.day).abs() <= 3)
                if (!named.contains(m.id)) m.id,
          ];
          if (peerId == null) {
            expect(fits, isEmpty, reason: why);
          } else {
            expect(fits, contains(peerId), reason: why);
            named.add(peerId);
          }
          if (peerId != null && u.nextInt(5) > 0) {
            met['join'] = met['join']! + 1;
            choice = JoinTransfer(peerId);
          } else if (t.nextInt(5) == 0) {
            isLeftOut.add(seen.line);
            choice = const LeaveOut();
          } else if (isWithdrawal && purse != null) {
            met['cash'] = met['cash']! + 1;
            choice = CreateWithdrawal(purse);
          } else {
            choice = const CreateEntry();
          }
      }
      chosen.add((seen: seen, choice: choice));
    }
    for (final one in asked) {
      one
        ..wasHeld = one.isHeld
        ..earlier = one.fee == null && one.m.twin == null ? one.m.line : null
        ..earlierText = texts[one.row]
        ..former = one.money
        ..minor = one.fee == null ? one.m.minor : one._fee!.minor
        ..realised = one.fee == null ? one.m.realised : one._fee!.realised
        ..splits = one.m.splits;
    }
    final by = taught();
    final read = StatementImport(
      accountId: a,
      fileName: 'file',
      sha256: '${++serial}',
      lines: chosen,
    );
    final isConfirmed = chosen.any(
      (line) => switch (line.choice) {
        JoinTransfer(:final peerId) => isHeld(
          all.singleWhere((m) => m.id == peerId),
        ),
        _ => false,
      },
    );
    await refused(
      isConfirmed,
      () => store.imports.save(read, changeAt(minute++)),
    );
    final id = await store.imports.save(
      read,
      changeAt(minute++),
      evenReconciled: isConfirmed,
    );
    for (final one in asked) {
      texts[one.row] = one.line.label;
      final (m, minor) = (one.m, one.line.amount.minor);
      if (one._fee case final fee?) {
        completed.add(one.fee!);
        fee
          ..minor = minor
          ..realised = fee.code != null;
      } else if (m.twin case final twin?) {
        met['both'] = met['both']! + 1;
        completed.add(twin.row);
        twin.line = one.line;
      } else if (m.kind == 'move') {
        completed.add(m.id);
      } else {
        m
          ..line = one.line
          ..realised = m.originalCode != null;
        if (m.own != minor) {
          m.minor = minor;
          await reshare(m);
        }
      }
      one
        ..written = one.money
        ..after = m.splits;
    }
    final made = {
      for (final row
          in await db
              .customSelect(
                'SELECT id, amount_minor AS m, description_raw AS t '
                'FROM "transaction" WHERE '
                'import_batch_id = ? AND import_hash IS NOT NULL',
                variables: [Variable(id)],
              )
              .get())
        (row.read<int>('m'), row.read<String>('t')): row.read<String>('id'),
    };
    final shown = [...asked];
    for (final (:seen, :choice) in chosen) {
      final (one, minor) = (seen.line, seen.line.amount.minor);
      final payee = aliased
          .where((name) => one.label.contains('NOM $name'))
          .firstOrNull;
      if (choice case JoinTransfer(:final peerId)) {
        final peer = all.singleWhere((m) => m.id == peerId);
        final other = join(peer, made.remove((minor, one.label))!, one, a, id)
          ..payee = payee
          ..guess = guess(one.label, payee, by, isIncome: minor > 0);
        guessed.add(other.id);
        texts[other.id] = one.label;
        shown.add(Shown(one, other, isCreated: true));
        continue;
      }
      if (choice is! CreateEntry && choice is! CreateWithdrawal) continue;
      final isCash = choice is CreateWithdrawal;
      final m = Model(made.remove((minor, one.label))!, isCash ? 'move' : 'pay')
        ..account = a
        ..day = one.day.day
        ..minor = isCash ? -minor : minor
        ..line = one;
      if (isCash) {
        m
          ..to = purse
          ..received = -minor;
      } else {
        m
          ..payee = payee
          ..guess = guess(one.label, payee, by, isIncome: minor > 0)
          ..splits = [(m.guess, minor)];
        guessed.add(m.id);
      }
      texts[m.id] = one.label;
      all.add(m);
      if (seen case NewLine(:final peerId?) when choice is CreateEntry) {
        met['told apart'] = met['told apart']! + 1;
        notOne.add(minor < 0 ? (m.id, peerId) : (peerId, m.id));
      }
      shown.add(Shown(one, m, isCreated: true));
    }
    expect(made, isEmpty, reason: log.last);
    dropped.removeWhere(
      (one) => fresh.contains(one.$2) && !isLeftOut.contains(one.$2),
    );
    files.add((id: id, account: a, shown: shown));
  }

  /// An import is undone, whatever happened since to what it brought.
  Future<void> takeBack() async {
    // One in three takes a file that joined two rows, when there is one.
    final joined = [
      for (final m in all)
        if (m.twin case final twin? when twin.file != '') twin.file,
    ];
    final chance = t.nextInt(files.length);
    final wanted = joined.isEmpty ? null : joined[u.nextInt(joined.length)];
    final place = joined.isEmpty || u.nextInt(3) > 0
        ? chance
        : files.indexWhere((file) => file.id == wanted);
    final file = files[place];
    final since = [for (final later in files.skip(place + 1)) ...later.shown];
    log.add('undo import ${file.id}');
    // What the other file brought stays: the two are payments again first.
    final parted = [
      for (final m in all)
        if (m.twin case final twin?)
          if (twin.file == file.id ||
              file.shown.any((one) => one.isCreated && one.m == m) ||
              file.shown.any(
                (one) => one.isCreated && one.row == twin.other.id,
              ))
            m,
    ];
    final others = [for (final m in parted) m.twin!.other];
    final isPartHeld = parted.any((m) => !m.deleted && isHeld(m));
    parted.forEach(part);
    files.removeAt(place);
    Shown? nextOf(Shown one) => since
        .where((next) => next.row == one.row && !next.isCreated)
        .firstOrNull;
    final held =
        isPartHeld ||
        file.shown.any(
          (one) => one.isCreated
              ? isHeld(one.m)
              : nextOf(one) == null &&
                    !one.isGone &&
                    !one.m.deleted &&
                    one.isHeld &&
                    !one.wasHeld,
        );
    await refused(held, () => store.imports.undo(file.id, changeAt(minute++)));
    await store.imports.undo(file.id, changeAt(minute++), evenReconciled: held);
    for (final m in [...parted, ...others]) {
      await readParts(m);
    }
    for (final one in file.shown) {
      final m = one.m;
      final next = nextOf(one);
      if (!one.isCreated && next != null) {
        // The later file gives back what was there before the first one.
        if (next.former == one.written) {
          next
            ..former = one.former
            ..minor = one.minor
            ..realised = one.realised
            ..splits = one.splits;
        }
        next.wasHeld = one.wasHeld;
        if (next.earlier == one.line) next.earlier = one.earlier;
        if (next.earlierText == one.line.label) {
          next.earlierText = one.earlierText;
        }
        continue;
      }
      if (one.isCreated) {
        m
          ..deleted = true
          ..isForgotten = true
          ..line = null;
        dropped.add((file.account, one.line));
        continue;
      }
      if (texts[one.row] == one.line.label) texts[one.row] = one.earlierText;
      if (m.twin case final twin? when twin.row == one.row) {
        // One side of a transfer keeps its amount.
        if (twin.line == one.line) twin.line = one.earlier;
        continue;
      }
      if (m.twin?.other case final other? when other.id == one.row) {
        if (other.line == one.line) other.line = one.earlier;
        continue;
      }
      completed.remove(one.row);
      if (m.line == one.line) m.line = one.earlier;
      if (one.isGone || one.isHeld && !one.wasHeld) continue;
      if (one.money != one.written || one.former == one.written) continue;
      if (one._fee case final fee?) {
        fee
          ..minor = one.minor
          ..realised = one.realised;
        continue;
      }
      final wasWaiting = m.originalCode != null && one.minor == 0;
      if (wasWaiting && m.splits.length > 1) continue;
      final isAsWritten = '${m.splits}' == '${one.after}';
      m
        ..minor = one.minor
        ..realised = one.realised;
      if (isAsWritten) {
        m.splits = one.splits;
      } else if (m.splits.length == 1) {
        m.splits = [(m.splits.single.$1, one.minor)];
      } else if (!m.deleted) {
        await reshare(m);
      }
    }
    await settle();
  }

  /// What a statement of [day] says when it agrees, what it confirms then, and
  /// whether an amount that only waits for its rate, or that is a guess, is
  /// among it. The user says with [random] what is not on it.
  Future<
    ({
      Set<String> without,
      int stated,
      List<void Function()> confirms,
      bool isSure,
    })
  >
  stating(String a, int day, {Random? random}) async {
    var stated = opening[a]!;
    var isSure = true;
    final confirms = <void Function()>[];
    final open = await store.entries.watchOpen(a, until: d(day)).first;
    final without = {
      for (final one in open.lines)
        if (random?.nextInt(5) == 0) one.line.id,
    };
    final left = [
      for (final one in open.lines)
        if (without.contains(one.line.id)) one.line.amount.minor,
    ];
    for (final m in all) {
      for (final row in rowsOn(a, m)) {
        if (row.day > day || isOpenedWith(a, row.day)) continue;
        stated += row.minor;
        final isOut = open.lines.any(
          (one) =>
              without.contains(one.line.id) &&
              (one.line.id == row.id ||
                  // The row of the account that gave a part of it.
                  row.id == 'cover of ${m.id}' &&
                      one.entry.id == m.id &&
                      one.line.id != m.id &&
                      !m.fees.containsKey(one.line.id) ||
                  // Which row of a transfer it is, only its way tells.
                  m.kind == 'move' &&
                      one.entry.id == m.id &&
                      !m.fees.containsKey(row.id) &&
                      !m.fees.containsKey(one.line.id) &&
                      one.line.amount.minor.sign == row.minor.sign),
        );
        if (row.held || isOut) continue;
        isSure &= !row.isWaiting && !row.isGuess;
        if (!row.isWaiting) confirms.add(row.confirm);
      }
    }
    for (final minor in left) {
      stated -= minor;
    }
    return (
      without: without,
      stated: stated,
      confirms: confirms,
      isSure: isSure,
    );
  }

  /// A statement comes in. What it holds is confirmed when it agrees, less what
  /// the user says is not on it.
  Future<void> reconcile() async {
    final a = pick(accounts);
    final day = min(22, (statements[a]?.$1 ?? since[a] ?? 1) + r.nextInt(6));
    final (:without, :stated, :confirms, isSure: _) = await stating(
      a,
      day,
      random: r,
    );
    log.add('reconcile $a d$day $stated without $without');
    Future<int> say(int minor) async => (await store.accounts.reconcile(
      a,
      day: d(day),
      stated: money(minor, codes[a]!),
      without: without,
      change: changeAt(minute++),
    )).minor;
    expect(await say(stated + 7), 7, reason: log.last);
    expect(await say(stated), 0, reason: 'seed $seed ${log.last}');
    statements[a] = (day, stated);
    for (final confirm in confirms) {
      confirm();
    }
  }

  String? unexplained;

  /// The user checks an account as once a month: it has what the app says, or
  /// a difference that nobody can explain. Half of the time it is undone.
  Future<void> checkUp() async {
    final a = accounts[k.nextInt(accounts.length)];
    final code = codes[a]!;
    final isCash = cash.contains(a);
    final isGap = !isCash && since[a] != null && k.nextInt(3) > 0;
    final day = isCash
        ? const [15, 22][k.nextInt(2)]
        : min(22, (statements[a]?.$1 ?? since[a] ?? 1) + k.nextInt(6));
    final of = await stating(a, day, random: isGap ? k : null);
    final Change(:at, :newId) = changeAt(minute++);
    final change = Change(at: at, today: d(day), newId: newId);
    final isBack = k.nextBool();
    final before = await wholeOf(db);
    final Checked done;
    Model? made;
    var what = 'the same';
    if (isGap) {
      what = 'a difference';
      final gap = (k.nextBool() ? 1 : -1) * (1 + k.nextInt(60000));
      log.add('difference $a d$day ${of.stated} and $gap of ${of.without}');
      Future<Checked> note(int shown) => store.checks.difference(
        a,
        day: d(day),
        stated: money(of.stated + gap, code),
        gap: money(shown, code),
        without: of.without,
        language: 'fr',
        change: change,
      );
      await expectLater(note(gap + 1), throwsA(isA<BalanceMoved>()));
      if (!of.isSure) {
        await expectLater(note(gap), throwsA(isA<BalanceMoved>()));
        await expectAs(db, before, reason: log.last);
        met['a difference refused'] = met['a difference refused']! + 1;
        return;
      }
      done = await note(gap);
      final row = await db
          .customSelect(
            'SELECT t.id, s.category_id FROM "transaction" t '
            'JOIN transaction_split s ON s.transaction_id = t.id '
            'JOIN category c ON c.id = s.category_id '
            "WHERE c.system_key = 'unexplained' AND t.deleted_at IS NULL "
            'ORDER BY t.created_at DESC LIMIT 1',
          )
          .getSingle();
      final category = row.read<String>('category_id');
      made = Model(row.read('id'), 'pay')
        ..account = a
        ..day = day
        ..isUnexplained = true
        ..heldOut = true
        ..minor = gap
        ..splits = [(category, gap)];
    } else {
      final has = isCash ? inside(a, day) : of.stated;
      if (isCash && has < 0) return;
      log.add('the same $a d$day $has');
      Future<Checked> same(int shown) =>
          store.checks.same(a, shown: money(shown, code), change: change);
      await expectLater(same(has + 1), throwsA(isA<BalanceMoved>()));
      done = await same(has);
    }
    if (isBack) {
      await store.checks.undo(done, changeAt(minute++));
      // The category stays, for the next one.
      if (made != null && unexplained == null) {
        before['category'] = (await wholeOf(db))['category']!;
      }
      await expectAs(db, before, reason: 'seed $seed ${log.last}');
    } else if (isCash) {
      final has = inside(a, day);
      sheets.add((a, day, null, has));
      counted[a] = (day, has);
    } else {
      statements[a] = (day, of.stated + (made?.minor ?? 0));
      for (final confirm in of.confirms) {
        confirm();
      }
      if (made != null) all.add(made);
    }
    unexplained ??= made?.splits.single.$1;
    final undone = isBack ? '$what, and undone' : what;
    met[undone] = met[undone]! + 1;
  }

  /// What is confirmed, and whether it still is what each statement said.
  Future<void> statementsHold() async {
    for (final h in await store.accounts.watchBalances(d(22)).first) {
      final id = h.account.id!;
      final mine = [
        for (final m in all)
          for (final move in m.moves())
            if (move.account == id && !isOpenedWith(id, move.day)) move,
      ];
      final why = 'seed $seed ${h.account.name} after ${log.last}';
      expect(h.statement?.day, switch (statements[id]) {
        (final day, _) => d(day),
        null => null,
      });
      if (statements[id] case (_, final said)) {
        final held = [
          for (final move in mine)
            if (move.held) move.minor,
        ].fold(opening[id]!, (a, b) => a + b);
        expect(h.agrees, held == said, reason: why);
      }
      final open = await store.entries.watchOpen(id, until: d(22)).first;
      expect(
        [for (final one in open.lines) one.line.amount.minor]..sort(),
        [
          for (final move in mine)
            if (!move.held) move.minor,
        ]..sort(),
        reason: why,
      );
    }
  }

  /// The rate each purchase abroad and each conversion is measured against.
  Future<void> yardsticks() async {
    for (final m in all) {
      if (m.deleted) continue;
      final (from, to, reference) = switch (await store.entries.read(m.id)) {
        Payment(:final amount, :final foreign?) => (
          foreign.original.currency,
          amount.currency,
          foreign.reference,
        ),
        Transfer(:final sent, :final received, :final reference)
            when sent.currency.code != received.currency.code =>
          (sent.currency, received.currency, reference),
        _ => (null, null, null),
      };
      if (from == null) continue;
      final wanted = tables.rate(from.code, to!.code, m.day);
      final has = reference == null
          ? null
          : AppliedRate.of(reference, from: from, day: d(m.day)).value;
      final why =
          '${m.kind} ${from.code}>${to.code} d${m.day} is measured against '
          '$has of ${reference?.day}, wants $wanted after ${log.last}';
      expect(has == null, wanted == null, reason: why);
      if (has == null) continue;
      // A stored rate of two others keeps so many figures and no more.
      final ratio =
          has.toDouble() * wanted!.$2.toDouble() / wanted.$1.toDouble();
      expect(ratio, closeTo(1, 1e-6), reason: why);
    }
  }

  Future<void> check(Iterable<int> days) async {
    for (final m in all) {
      if (m.deleted || m.originalCode == null || m.realised) continue;
      final read = (await store.entries.read(m.id))! as Payment;
      if (read.amount.minor != m.minor) {
        final f = read.foreign!;
        fail(
          'STALE ${m.originalCode}>${codes[m.account]} d${m.day} '
          'has ${read.amount.minor} wants ${m.minor} rateDay ${f.rateDay} '
          'source ${f.source} ref ${f.reference?.day} ${f.reference?.kind} '
          'after ${log.last} tables ${tables.of}',
        );
      }
    }
    for (final day in days) {
      final held = await store.accounts.watchBalances(d(day)).first;
      final wanted = {...opening};
      for (final m in all) {
        for (final move in m.moves()) {
          // What came before the balance that was typed is taken back out of
          // it, one day after the other.
          final way = switch (isOpenedWith(move.account, move.day)) {
            true => move.day > day ? -1 : 0,
            false => move.day <= day ? 1 : 0,
          };
          wanted[move.account] = wanted[move.account]! + way * move.minor;
        }
      }
      expect(
        {for (final h in held) h.account.id!: h.balance.minor},
        wanted,
        reason: 'seed $seed day $day after ${log.reversed.take(4).toList()}',
      );
    }
  }

  /// Looks for something at random, and by hand in a plain list of lines.
  Future<void> look() async {
    T? some<T>(T Function() make) => r.nextInt(4) == 0 ? make() : null;
    final text = some(() => pick(looked.keys.toList()));
    final from = some(() => 1 + r.nextInt(15));
    final to = some(() => 8 + r.nextInt(15));
    final least = some(() => r.nextInt(300));
    final most = some(() => r.nextInt(3000));
    final account = some(() => pick(accounts));
    final category = some(
      () => pick([
        ...categories,
        feeCategory,
        untracked,
        none,
        parentOf[none]!,
        for (final id in categories) ?parentOf[id],
      ]),
    );
    final tag = some(() => 't${r.nextInt(4)}');
    final code = some(() => pick(exps.keys.toList()));
    final named = await idsOfNames();
    final person = named.isNotEmpty && n.nextInt(3) == 0
        ? named.keys.elementAt(n.nextInt(named.length))
        : null;

    final lines = <Line>[
      for (final m in all)
        if (!m.deleted) ...[
          for (final (i, move) in [
            // Whatever was paid by whom, one looks for a purchase whole.
            if (m.kind == 'pay')
              Move(m.account, m.day, m.minor)
            else
              ...m.moves().take(2),
          ].indexed)
            (
              id: m.id,
              move: move,
              // Joined to another row, a payment keeps its payee for itself.
              text: [
                m.note ?? '',
                if (m.twin case final twin? when (i == 0) != (m.id == twin.row))
                  twin.other.payee ?? ''
                else
                  m.payee ?? '',
                // It names the person in the place of a payee.
                if (m.isLoan) forWhom(m).single!,
                ?m.isIn?.name,
              ].join(' ').toLowerCase(),
              tags: m.tags,
              splits: m.splits,
              whom: forWhom(m),
              foreign: m.originalCode == null
                  ? null
                  : (
                      code: m.originalCode!,
                      minor: m.originalMinor!,
                      realised: m.realised,
                    ),
              giver: m.cover?.account,
              isLoan: m.isLoan,
              isUnexplained: m.isUnexplained,
            ),
          for (final MapEntry(:key, :value) in m.fees.entries)
            (
              id: key,
              move: value,
              text: '',
              tags: const {},
              splits: [(feeCategory, value.minor)],
              whom: [null],
              foreign: value.code == null
                  ? null
                  : (
                      code: value.code!,
                      minor: value.typed!,
                      realised: value.realised,
                    ),
              giver: null,
              isLoan: false,
              isUnexplained: false,
            ),
        ],
    ];
    bool isWaiting(Line line) => switch (line.foreign) {
      final foreign? =>
        !foreign.realised &&
            tables.convert(
                  foreign.minor,
                  foreign.code,
                  codes[line.move.account]!,
                  line.move.day,
                ) ==
                null,
      null => false,
    };
    // Without one, it is in the category that says so.
    bool isIn(String? id) =>
        (id ?? none) == category || parentOf[id ?? none] == category;
    // One part is all that is asked for.
    final isPart = category != null || person != null;
    bool isAsked((String?, int) split, String? name) =>
        (category == null || isIn(split.$1)) &&
        (person == null || name == person);
    Iterable<int> asked(Line line) => [
      for (final (i, split) in line.splits.indexed)
        if (isAsked(split, line.whom[i])) split.$2,
    ];
    bool side(String own, int minor) {
      var unit = 1;
      for (var i = 0; i < exps[own]!; i++) {
        unit *= 10;
      }
      return (code == null || own == code) &&
          (least == null || minor.abs() >= least * unit) &&
          (most == null || minor.abs() <= most * unit);
    }

    final hits = [
      for (final line in lines)
        if ((text == null ||
                looked[text]!.split(' ').every(line.text.contains)) &&
            (from == null || line.move.day >= from) &&
            (to == null || line.move.day <= to) &&
            (account == null ||
                line.move.account == account ||
                line.giver == account) &&
            (tag == null || line.tags.contains(tag)) &&
            (!isPart || asked(line).isNotEmpty) &&
            ((side(codes[line.move.account]!, line.move.minor) &&
                    // Waiting for a rate, it has no amount in the account.
                    (!isWaiting(line) || least == null && most == null)) ||
                (line.foreign != null &&
                    side(line.foreign!.code, line.foreign!.minor))))
          line,
    ];
    final totals = <String, (int, int, int)>{};
    for (final line in hits) {
      if (line.isLoan || line.isUnexplained) continue;
      final own = codes[line.move.account]!;
      final (total, estimated, waiting) = totals[own] ?? (0, 0, 0);
      final isLate = isWaiting(line);
      totals[own] = (
        total +
            (isPart ? asked(line).fold(0, (a, b) => a + b) : line.move.minor),
        estimated +
            (line.foreign != null && !line.foreign!.realised && !isLate
                ? 1
                : 0),
        waiting + (isLate ? 1 : 0),
      );
    }
    final filter = EntryFilter(
      text: text ?? '',
      from: from == null ? null : d(from),
      to: to == null ? null : d(to),
      least: least == null ? null : Decimal.fromInt(least),
      most: most == null ? null : Decimal.fromInt(most),
      accountId: account,
      categoryId: category,
      personId: named[person],
      tag: tag,
      currency: code == null ? null : Currency.of(code),
    );
    final found = await store.entries.watchFound(filter, limit: 100000).first;
    final why =
        'seed $seed: $text d$from-$to $least-$most $account $category $tag '
        '$code $person after ${log.last}';
    final ids = {for (final line in hits) line.id};
    expect({for (final e in found.entries) e.id}, ids, reason: why);
    expect(found.entries, hasLength(ids.length), reason: why);
    expect(found.count, ids.length, reason: why);
    expect(found.loans, hits.where((line) => line.isLoan).length, reason: why);
    expect(
      found.corrections,
      hits.where((line) => line.isUnexplained).length,
      reason: why,
    );
    expect(
      {
        for (final one in found.totals)
          one.total.currency.code: (
            one.total.minor,
            one.estimated,
            one.unconverted,
          ),
      },
      totals,
      reason: why,
    );
    // What came back for them, in the shares of what was asked for: each part
    // is within one unit of its own.
    final backs = <String, (double, int)>{};
    for (final m in all) {
      if (!m.isOutgoing || !ids.contains(m.id) || waits(m)) continue;
      final paid = min(backFor(m).$1, -m.minor);
      if (paid == 0) continue;
      final shares = [
        for (final (i, split) in m.splits.indexed)
          if (isAsked(split, forWhom(m)[i])) split.$2,
      ].fold(0, (a, b) => a + b);
      final (sum, parts) = backs[codes[m.account]!] ?? (0, 0);
      backs[codes[m.account]!] = (
        sum + paid * shares / m.minor,
        parts + (isPart ? m.splits.length : 0),
      );
    }
    for (final one in found.totals) {
      final (sum, parts) = backs[one.total.currency.code] ?? (0, 0);
      expect(
        one.paidBack.minor,
        // What dividing loses is far less than a unit.
        closeTo(sum, parts + 0.01),
        reason: 'back, $why',
      );
      if (sum > 0) met['told back'] = met['told back']! + 1;
    }
    looks[ids.isEmpty] = looks[ids.isEmpty]! + 1;
  }

  /// Out of the ledger and into a new one, where the history goes on: what a
  /// restore loses is missed by what comes after.
  Future<void> moveOut() async {
    Future<Map<String, List<Object?>>> rows() async => {
      for (final table in db.allTables)
        if (table.actualTableName != 'setting')
          table.actualTableName: [
            for (final row in await db.select(table).get()) '$row',
          ],
    };
    final before = await rows();
    final (rows: ledger, blocking: _) = await store.backup.read(
      changeAt(minute++),
    );
    final emptied = db;
    db = StoreDatabase(memory());
    store = Store(db);
    expect(await store.backup.fill(ledger!), isEmpty);
    await emptied.close();
    expect(await rows(), before, reason: 'seed $seed');
  }

  Future<void> deep() async {
    Future<List<QueryRow>> q(String sql) => db.customSelect(sql).get();
    expect(
      await q(
        'SELECT t.id FROM "transaction" t WHERE t.deleted_at IS NULL AND '
        't.transfer_peer_id IS NULL AND t.amount_minor <> (SELECT '
        'coalesce(sum(s.amount_minor), 0) FROM transaction_split s WHERE '
        's.transaction_id = t.id AND s.deleted_at IS NULL)',
      ),
      isEmpty,
      reason: 'invariant 1',
    );
    expect(
      await q(
        'SELECT t.id FROM "transaction" t JOIN account a ON a.id = '
        't.account_id WHERE a.currency <> t.currency',
      ),
      isEmpty,
      reason: 'invariant 2',
    );
    expect(
      await q(
        'SELECT t.id FROM "transaction" t LEFT JOIN "transaction" p ON p.id = '
        't.transfer_peer_id WHERE t.transfer_peer_id IS NOT NULL AND '
        '(p.transfer_peer_id <> t.id OR (p.deleted_at IS NULL) <> '
        '(t.deleted_at IS NULL) OR p.amount_minor * t.amount_minor >= 0 OR '
        't.deleted_at IS NULL AND (SELECT count(*) FROM conversion c WHERE '
        'c.deleted_at IS NULL AND c.leg_out_id IN (t.id, p.id)) <> '
        '(t.currency <> p.currency))',
      ),
      isEmpty,
      reason: 'invariant 3',
    );
    expect(
      await q(
        'SELECT c.id FROM conversion c JOIN "transaction" t ON t.id = '
        'c.leg_out_id WHERE c.deleted_at IS NULL AND '
        't.transfer_peer_id IS NULL',
      ),
      isEmpty,
      reason: 'a conversion without a transfer',
    );
    // The same as the app looks at it every day: a false alarm would refuse
    // every backup.
    expect(
      [
        for (final breach in await store.health.check())
          '${breach.broken} ${breach.entries}',
      ],
      isEmpty,
      reason: 'seed $seed ${log.last}',
    );
    // Which entries carry the mark of a file, and of which line.
    final marks = {
      for (final row in await q(
        'SELECT id, import_hash AS h, booked_on AS b FROM "transaction"',
      ))
        row.read<String>('id'): (
          row.readNullable<String>('h'),
          row.readNullable<String>('b'),
        ),
    };
    void isMarked(String row, StatementLine? line, String account) => expect(
      marks[row],
      line == null
          ? (null, null)
          : (importHashesOf([line], account).single, '${line.day}'),
      reason: 'seed $seed $row ${log.last}',
    );
    for (final m in all) {
      if (m.deleted) continue;
      if (m.kind == 'pay') isMarked(m.id, m.line, m.account);
      if (m.twin case final twin?) {
        final isOut = m.id == twin.row;
        isMarked(twin.row, twin.line, isOut ? m.account : m.to!);
        isMarked(twin.other.id, twin.other.line, isOut ? m.to! : m.account);
      }
    }
    expect(
      await q(
        'SELECT id FROM transaction_split WHERE '
        "(category_id IS NULL) <> (category_source = 'none') OR "
        "category_source NOT IN ('learned', 'words', 'starter') AND "
        'coalesce(confidence_bp, evidence) IS NOT NULL OR '
        "category_source IN ('none', 'payee_default') AND "
        'confirmed_at IS NOT NULL OR '
        "category_source IN ('learned', 'words', 'starter') AND "
        'proposed_category_id IS NOT category_id',
      ),
      isEmpty,
      reason: 'what is known of a guess, seed $seed ${log.last}',
    );
    // What the app learned, against the same counted entry by entry.
    final by = taught();
    expect(await db.wordHits(), by.words, reason: 'words, seed $seed');
    final names = {
      for (final one in await store.payees.watch().first) one.id: one.name,
    };
    expect(
      {
        for (final MapEntry(:key, :value) in (await db.payeeMemories(
          d(22),
        )).entries)
          if (value.confirmed.isNotEmpty) names[key]!: value.confirmed,
      },
      by.payees,
      reason: 'payees, seed $seed',
    );
    // What each category got.
    final wanted = <String?, Map<String, int>>{};
    void add(String? category, String code, int minor) {
      final by = wanted.putIfAbsent(category, () => {});
      by[code] = (by[code] ?? 0) + minor;
    }

    for (final m in all.where((m) => !m.deleted)) {
      for (final (category, minor) in m.splits) {
        add(category, codes[m.account]!, minor);
      }
      for (final fee in m.fees.values) {
        add(feeCategory, codes[fee.account]!, fee.minor);
      }
    }
    final got = <String?, Map<String, int>>{};
    for (final row in await q(
      'SELECT s.category_id AS c, t.currency AS u, sum(s.amount_minor) AS m '
      'FROM transaction_split s JOIN "transaction" t ON t.id = '
      's.transaction_id WHERE s.deleted_at IS NULL AND t.deleted_at IS NULL '
      'GROUP BY 1, 2',
    )) {
      got.putIfAbsent(row.read('c'), () => {})[row.read('u')] = row.read('m');
    }
    for (final by in [wanted, got]) {
      by.values.toList().forEach((m) => m.removeWhere((_, v) => v == 0));
      by.removeWhere((_, v) => v.isEmpty);
    }
    expect(got, wanted, reason: 'categories, seed $seed');
    for (final m in all) {
      final read = await store.entries.read(m.id);
      if (m.deleted) {
        expect(read, isNull);
        continue;
      }
      expect(read!.problems, isEmpty, reason: 'seed $seed ${log.last}');
      expect(read.expiresOn, m.until, reason: 'seed $seed ${m.id} ${log.last}');
      switch (read) {
        case Payment(
          :final amount,
          :final splits,
          :final foreign,
          :final day,
          :final cover,
        ):
          expect(amount.minor, m.minor);
          expect(
            (cover?.accountId, cover?.amount.minor),
            (
              m.cover?.account,
              switch (m.cover) {
                final cover? => -cover.minor,
                null => null,
              },
            ),
          );
          expect(day, d(m.day));
          expect([
            for (final s in splits) (s.categoryId, s.amount.minor),
          ], m.splits);
          expect(
            [for (final s in splits) s.person?.toLowerCase()],
            forWhom(m),
            reason: 'seed $seed ${m.id} ${log.last}',
          );
          expect(foreign?.original.minor, m.originalMinor);
          expect([for (final s in splits) ?s.original?.minor], m.typed);
        case Transfer(:final sent, :final received, :final fromId, :final toId):
          expect((sent.minor, received.minor), (m.minor, m.received));
          expect((fromId, toId), (m.account, m.to));
      }
    }
    expect((await idsOfNames()).keys.toSet(), people);
    final listed = await store.entries.watchLatest(limit: 100000).first;
    final expected = {
      for (final m in all)
        if (!m.deleted) ...[m.id, ...m.fees.keys],
    };
    expect({for (final e in listed) e.id}, expected);
    expect(listed.length, expected.length);
  }

  Future<void> remove(Model m) async {
    log.add('delete ${m.id}');
    final held = isHeld(m);
    await refused(held, () => store.entries.delete(m.id, changeAt(minute++)));
    await store.entries.delete(m.id, changeAt(minute++), evenReconciled: held);
    m.deleted = true;
  }

  /// The user undoes a new entry, and with it what the counts held of it.
  Future<void> letGo() async {
    final last = sayable;
    sayable = null;
    if (last == null) return;
    final (m, said) = last;
    // A statement that held it gives it back.
    if (m.deleted || isHeld(m) && !said.any((one) => one.$1.isStatement)) {
      return;
    }
    await remove(m);
    for (final (one, a, gap, part) in said) {
      log.add('let go ${gap.id} $part');
      await store.counts.unexplain(one, changeAt(minute++));
      if (gap.isUnexplained) {
        leave(gap, gap.deleted ? part : gap.minor + part);
      } else if (isGap(a, gap)) {
        leave(gap, gap.minor + part);
      } else if (gap.deleted) {
        gap.deleted = false;
        if (isGap(a, gap)) leave(gap, part);
      }
    }
    met['let go'] = met['let go']! + 1;
    await settle();
  }

  final counts = <String, int>{};

  /// A history of another app comes in, and out again: it was never there.
  Future<void> moveIn() async {
    final before = await wholeOf(db);
    const former = ['one', 'two', 'three', 'new'];
    String written(Money of) =>
        Decimal.fromBigInt(BigInt.from(of.minor.abs()))
            .shift(-of.currency.storageExponent)
            .toString();
    final rows = <FormerRow>[];
    void row(FormerKind kind, Day day, Money amount, String on, [String? to]) =>
        rows.add(
          FormerRow(
            id: 'f${rows.length}',
            kind: kind,
            day: '$day',
            accountId: on,
            amount: written(amount),
            categoryId: to == null ? 'things' : null,
            pairId: to,
          ),
        );
    String? of(String account) => accounts.indexOf(account) < 3
        ? former[accounts.indexOf(account)]
        : null;
    for (final one in await store.entries.readWhole()) {
      if (h.nextInt(3) == 0) continue;
      switch (one) {
        case Payment(:final accountId, :final amount, :final day)
            when of(accountId) != null && !amount.isZero:
          row(
            amount.isNegative ? .expense : .income,
            day,
            amount,
            of(accountId)!,
          );
        case Transfer(:final fromId, :final toId, :final sent, :final received)
            when of(fromId) != null && of(toId) != null && !sent.isZero:
          row(.movedOut, one.day, sent, of(fromId)!, 'm${one.id}');
          row(.movedIn, one.day, received, of(toId)!, 'm${one.id}');
        case _:
          break;
      }
    }
    for (var i = 20; i > 0; i--) {
      row(
        FormerKind.values[h.nextInt(2)],
        d(1 + h.nextInt(22)),
        money(1 + h.nextInt(90000), 'EUR'),
        h.nextBool() ? 'new' : 'one',
      );
    }
    final ledger = FormerLedger(
      accounts: [
        for (final (i, id) in former.indexed)
          FormerAccount(
            id: id,
            name: id,
            currencyCode: i == 2 ? 'TND' : 'EUR',
            kind: .current,
          ),
      ],
      categories: const [FormerCategory(id: 'things', name: 'Bricoles')],
      rows: rows,
    );
    final end = d(8 + h.nextInt(15));
    rows.removeWhere((one) => Day.parse(one.day) > end);
    final reading = readFormer(ledger, today: today);
    bool isIt(int of) => h.nextInt(of) == 0;
    final choices = MovingChoices(
      door: isIt(2) ? .clean : .history,
      accounts: {for (var i = 0; i < 3; i++) former[i]: accounts[i]},
      habitsSince: d(1 + h.nextInt(9)),
      learnsNothing: isIt(3),
      joined: {if (isIt(3)) 'new': 'one'},
      left: {if (isIt(4)) 'two'},
      targets: {
        for (final isIncome in [true, false])
          if (isIt(4))
            (categoryId: 'things', isIncome: isIncome): const ToStart(),
      },
      realBalances: {if (isIt(4)) 'one': h.nextInt(90000) - 30000},
    );
    final file = (
      name: 'former',
      sha256: 'former',
      readAt: changeAt(h.nextInt(minute)).at,
      former: ledger,
      reading: reading,
      choices: choices,
      plan: Mover(
        former: ledger,
        reading: reading,
        proposals: const [],
        gifts: (given: const ToNothing(), received: const ToNothing()),
      ).plan(choices, today: today),
    );
    final here = await store.moving.preview(file, today: today, somebody: 'x');
    final had = {for (final one in await store.entries.readWhole()) one.id};
    met['moved in'] = met['moved in']! + 1;
    met['started clean'] =
        met['started clean']! + (choices.door == .clean ? 1 : 0);
    met['later than a file'] = met['later than a file']! + here.staying.length;
    for (final one in here.entries) {
      if (one.found == .once) {
        met['here and there'] = met['here and there']! + 1;
      }
    }
    final batch = await store.moving.save(
      file,
      changeAt(minute++),
      stamp: here.stamp,
      words: MovingWords(language: 'fr', somebody: 'x', countryOf: (_) => 'FR'),
    );
    expect(await store.health.check(), isEmpty, reason: 'in, seed $seed');
    final stays = choices.door == .clean
        ? had
        : {for (final one in here.staying) one.id};
    expect(
      {
        for (final one in await store.entries.readWhole())
          if (had.contains(one.id)) one.id,
      },
      stays,
      reason: 'in, seed $seed',
    );
    await store.moving.undo(batch, changeAt(minute++));
    await expectAs(db, before, reason: 'seed $seed\n${log.join('\n')}');
  }

  for (var i = 0; i < _operations; i++) {
    final live = [
      for (final m in all)
        if (!m.deleted) m,
    ];
    final gone = [
      for (final m in all)
        if (m.deleted && !m.isForgotten) m,
    ];
    final x = r.nextInt(114);
    String what;
    if (x < 25 || live.isEmpty) {
      what = 'create payment';
      await pay(null);
    } else if (x < 45) {
      what = 'create transfer';
      await move(null);
    } else if (x < 72) {
      final m = pick(live);
      if (m.isUnexplained) continue;
      what = 'edit ${m.kind}';
      await (m.kind == 'pay' ? pay(m) : move(m));
    } else if (x < 82) {
      what = 'delete';
      await remove(pick(live));
    } else if (x < 87 && gone.isNotEmpty) {
      final m = pick(gone);
      what = 'undo';
      log.add('undo ${m.id}');
      await store.entries.bringBack(m.id, changeAt(minute++));
      m.deleted = false;
      // What became a loan meanwhile is repaid by nothing, and repays nothing.
      for (final by in all) {
        if (by.repays case final of? when by == m || of == m) {
          if (by.isLoan || of.isLoan) by.repays = null;
        }
      }
      await settle();
    } else if (x < 90) {
      final m = pick(live);
      if (m.fees.isEmpty) continue;
      what = 'delete fee';
      final fee = pick(m.fees.keys.toList());
      log.add('delete fee $fee');
      final held = m.fees[fee]!.held;
      await refused(held, () => store.entries.delete(fee, changeAt(minute++)));
      await store.entries.delete(fee, changeAt(minute++), evenReconciled: held);
      m.fees.remove(fee);
    } else if (x < 93) {
      final paying = [
        for (final m in live)
          if (m.fees.isNotEmpty) m,
      ];
      if (paying.isEmpty) continue;
      what = 'fee abroad';
      await feeAbroad(pick(paying));
    } else if (x < 95) {
      what = 'typed rate';
      await typedRate();
    } else if (x >= 108) {
      what = 'count';
      await count();
    } else if (x >= 100) {
      what = 'reconcile';
      await reconcile();
    } else {
      what = 'rate';
      await table();
    }
    counts[what] = (counts[what] ?? 0) + 1;
    if (t.nextInt(5) == 0) {
      final isBack = files.isNotEmpty && t.nextInt(3) == 0;
      what = isBack ? 'undo import' : 'import';
      counts[what] = (counts[what] ?? 0) + 1;
      await (isBack ? takeBack() : bring());
    }
    final pairs = [
      for (final m in all)
        if (!m.deleted && m.twin != null) m,
    ];
    if (pairs.isNotEmpty) {
      final pair = pairs[u.nextInt(pairs.length)];
      final chance = u.nextInt(24);
      if (chance == 0) await remove(pair);
      if (chance == 1) await move(pair, isTurned: true);
    }
    if (v.nextInt(2) == 0) await answer();
    if (y.nextInt(4) == 0) await letGo();
    if (p.nextInt(4) == 0) await pair();
    if (s.nextInt(3) == 0) await repay();
    final plain = [
      for (final m in all)
        if (m.isOutgoing) m,
    ];
    if (plain.isNotEmpty && c.nextInt(5) == 0) {
      await cover(plain[c.nextInt(plain.length)]);
    }
    if (n.nextInt(8) == 0) await rename();
    if (o.nextInt(3) == 0) await lend();
    if (g.nextInt(3) == 0) await happen();
    if (k.nextInt(5) == 0) await checkUp();
    await eventsHold();
    await loansHold();
    await repaymentsHold();
    await monthHolds();
    if (q.nextInt(6) == 0) await limit();
    if (q.nextInt(3) == 0) await budgetHolds();
    await check([1 + r.nextInt(22), 22]);
    await look();
    await statementsHold();
    if (i % 25 == 0) {
      await check([for (var n = 1; n <= 22; n++) n]);
      await deep();
      await yardsticks();
      await moveOut();
    }
    if (i % 60 == 59) await moveIn();
  }
  await yardsticks();
  await check([for (var n = 1; n <= 22; n++) n]);
  await deep();
  expect({
    for (final held in await store.accounts.watchBalances(d(22)).first)
      if (held.count case (:final day, counted: final money))
        held.account.id: (day, money.minor),
  }, counted.map((id, one) => MapEntry(id, (d(one.$1), one.$2))));
  expect(looks[false], greaterThan(_operations ~/ 4), reason: '$looks');
  return {
    for (final MapEntry(key: kind, value: times) in counts.entries)
      'done: $kind': times,
    ...met,
    for (final MapEntry(key: kind, value: times) in said.entries)
      'repaid: $kind': times,
    for (final MapEntry(key: kind, value: times) in budgets.entries)
      'budget: $kind': times,
  };
}
