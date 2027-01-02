import 'package:engines/src/ledger/entry.dart' show largestAmount;
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/moving/former_names.dart';
import 'package:engines/src/moving/moving_categories.dart';
import 'package:engines/src/time/day.dart';

/// One text of an old category, as [formerKey] writes it.
typedef FormerTextKey = ({FormerUse use, String text});

/// An event to make, and the old rows that are of it.
typedef EventChoice = ({
  String name,
  EventKind kind,
  Day first,
  Day last,
  Set<String> rowIds,
});

/// The two ways in: from what each account holds today, or with all that the
/// other app wrote.
enum MovingDoor { clean, history }

/// What the user decided about the things of another app, by the identifiers
/// of its file: a file picked again later finds its answers.
final class MovingChoices {
  const new({
    this.accounts = const {},
    this.targets = const {},
    this.texts = const {},
    this.people = const {},
    this.rowPeople = const {},
    this.stillOwed = const {},
    this.settledParts = const {},
    this.gifts = const {},
    this.events = const [],
    this.takenOut = const {},
    this.repeats = const {},
    this.realBalances = const {},
    this.habitsSince,
    this.door,
    this.accountNames = const {},
    this.accountTypes = const {},
    this.joined = const {},
    this.left = const {},
    this.taken = const {},
    this.leftPeople = const {},
    this.repeatNames = const {},
    this.learnsNothing = false,
    this.owedInAll = const {},
  });

  /// Reads what [toJson] wrote, this version or the one before, which asked for
  /// less. Throws a [FormatException] for anything else.
  factory of(Object? json) {
    final map = _object(json);
    return MovingChoices(
      accounts: _eachOnce(_map(map['accounts'])),
      targets: {
        for (final one in _objects(map['targets'])) _useOf(one): _targetOf(one),
      },
      texts: {
        for (final one in _objects(map['texts']))
          (use: _useOf(one), text: _text(one['text'])): _targetOf(one),
      },
      people: _map(map['people']),
      rowPeople: _map(map['row_people']),
      stillOwed: _list<String>(map['still_owed']).toSet(),
      settledParts: _list<String>(map['settled_parts'] ?? const []).toSet(),
      gifts: _list<String>(map['gifts']).toSet(),
      events: [
        for (final one in _objects(map['events']))
          (
            name: _text(one['name']),
            kind: _kindOf(one['kind']),
            first: Day.parse(_text(one['first'])),
            last: Day.parse(_text(one['last'])),
            rowIds: _list<String>(one['rows']).toSet(),
          ),
      ],
      takenOut: _list<String>(map['taken_out']).toSet(),
      repeats: _list<String>(map['repeats']).toSet(),
      realBalances: _small(_map(map['real_balances'])),
      habitsSince: switch (map['habits_since']) {
        null => null,
        final day => Day.parse(_text(day)),
      },
      door: switch (map['door']) {
        null => null,
        final one => MovingDoor.values.asNameMap()[one] ?? _refuse(one),
      },
      accountNames: _map(map['account_names'] ?? _none),
      accountTypes: {
        for (final MapEntry(:key, :value) in _object(
          map['account_types'] ?? _none,
        ).entries)
          key: AccountType.values.asNameMap()[value] ?? _refuse(value),
      },
      joined: _flat(_map(map['joined'] ?? _none)),
      left: _list<String>(map['left'] ?? const <String>[]).toSet(),
      taken: _list<String>(map['taken'] ?? const <String>[]).toSet(),
      leftPeople: _list<String>(map['left_people'] ?? const <String>[]).toSet(),
      repeatNames: _map(map['repeat_names'] ?? _none),
      learnsNothing: switch (map['learns_nothing']) {
        null => false,
        final bool isSo => isSo,
        final other => _refuse(other),
      },
      owedInAll: {
        for (final MapEntry(:key, :value) in _object(
          map['owed_in_all'] ?? _none,
        ).entries)
          key: _small(_map(value)),
      },
    );
  }

  /// Which account here each old one is. One that is absent is made. Two are
  /// never the same: what moved between them would move nowhere.
  final Map<String, String> accounts;

  /// Only what was changed or confirmed: the rest is as proposed.
  final Map<FormerUse, MovingTarget> targets;
  final Map<FormerTextKey, MovingTarget> texts;

  /// Who each old category of a loan is. One that is absent keeps its name.
  final Map<String, String> people;

  /// Who a row is about that named nobody.
  final Map<String, String> rowPeople;

  /// The people, as [formerKey] writes them, with whom it is not over.
  final Set<String> stillOwed;

  /// The parts of the file, by what says who they are, that are settled though
  /// their person still owes something: two people were made one in the app,
  /// and that was said of one of them.
  final Set<String> settledParts;

  /// The rows of loans that were gifts.
  final Set<String> gifts;
  final List<EventChoice> events;

  /// The rows that were there twice: they stay in the balance, and count as
  /// spent no more.
  final Set<String> takenOut;

  /// The repeating entries to make.
  final Set<String> repeats;

  /// What an old account really holds today, in the smallest unit.
  final Map<String, int> realBalances;

  /// Rows before it teach nothing.
  final Day? habitsSince;

  /// Null until the user chose.
  final MovingDoor? door;

  /// What the accounts to make are called, and what they are.
  final Map<String, String> accountNames;
  final Map<String, AccountType> accountTypes;

  /// The old accounts that are one with another old one, which stands for all
  /// of them: [accounts], [left] and [realBalances] speak of that one alone.
  final Map<String, String> joined;

  /// The accounts that are removed.
  final Set<String> left;

  /// Those closed in the other app that a clean start takes in all the same.
  final Set<String> taken;

  /// The people removed, as [formerKey] writes them.
  final Set<String> leftPeople;

  /// What the repeating entries are called.
  final Map<String, String> repeatNames;

  /// Whether no row teaches anything. [habitsSince] says nothing then.
  final bool learnsNothing;

  /// What is between the user and a person today, here included, in the
  /// smallest unit of each currency: by [formerKey] of the name. Of a clean
  /// start alone; above zero, they owe the user.
  final Map<String, Map<String, int>> owedInAll;

  /// The old account that stands for [id].
  String rootOf(String id) => joined[id] ?? id;

  /// The same but for what is given. [habitsSince] gives a day or none.
  MovingChoices copyWith({
    Map<String, String>? accounts,
    Map<FormerUse, MovingTarget>? targets,
    Map<FormerTextKey, MovingTarget>? texts,
    Map<String, String>? people,
    Map<String, String>? rowPeople,
    Set<String>? stillOwed,
    Set<String>? settledParts,
    Set<String>? gifts,
    List<EventChoice>? events,
    Set<String>? takenOut,
    Set<String>? repeats,
    Map<String, int>? realBalances,
    Day? Function()? habitsSince,
    MovingDoor? door,
    Map<String, String>? accountNames,
    Map<String, AccountType>? accountTypes,
    Map<String, String>? joined,
    Set<String>? left,
    Set<String>? taken,
    Set<String>? leftPeople,
    Map<String, String>? repeatNames,
    bool? learnsNothing,
    Map<String, Map<String, int>>? owedInAll,
  }) => MovingChoices(
    accounts: accounts ?? this.accounts,
    targets: targets ?? this.targets,
    texts: texts ?? this.texts,
    people: people ?? this.people,
    rowPeople: rowPeople ?? this.rowPeople,
    stillOwed: stillOwed ?? this.stillOwed,
    settledParts: settledParts ?? this.settledParts,
    gifts: gifts ?? this.gifts,
    events: events ?? this.events,
    takenOut: takenOut ?? this.takenOut,
    repeats: repeats ?? this.repeats,
    realBalances: realBalances ?? this.realBalances,
    habitsSince: habitsSince == null ? this.habitsSince : habitsSince(),
    door: door ?? this.door,
    accountNames: accountNames ?? this.accountNames,
    accountTypes: accountTypes ?? this.accountTypes,
    joined: joined ?? this.joined,
    left: left ?? this.left,
    taken: taken ?? this.taken,
    leftPeople: leftPeople ?? this.leftPeople,
    repeatNames: repeatNames ?? this.repeatNames,
    learnsNothing: learnsNothing ?? this.learnsNothing,
    owedInAll: owedInAll ?? this.owedInAll,
  );

  Map<String, Object?> toJson() => {
    'accounts': accounts,
    'targets': [
      for (final MapEntry(:key, :value) in targets.entries)
        {..._useJson(key), ..._targetJson(value)},
    ],
    'texts': [
      for (final MapEntry(:key, :value) in texts.entries)
        {..._useJson(key.use), 'text': key.text, ..._targetJson(value)},
    ],
    'people': people,
    'row_people': rowPeople,
    'still_owed': [...stillOwed],
    'settled_parts': [...settledParts],
    'gifts': [...gifts],
    'events': [
      for (final one in events)
        {
          'name': one.name,
          'kind': one.kind.name,
          'first': '${one.first}',
          'last': '${one.last}',
          'rows': [...one.rowIds],
        },
    ],
    'taken_out': [...takenOut],
    'repeats': [...repeats],
    'real_balances': realBalances,
    'habits_since': habitsSince?.toString(),
    'door': door?.name,
    'account_names': accountNames,
    'account_types': {
      for (final MapEntry(:key, :value) in accountTypes.entries)
        key: value.name,
    },
    'joined': joined,
    'left': [...left],
    'taken': [...taken],
    'left_people': [...leftPeople],
    'repeat_names': repeatNames,
    'learns_nothing': learnsNothing,
    'owed_in_all': owedInAll,
  };
}

Never _refuse(Object? json) => throw FormatException('no choices', json);

Map<String, Object?> _object(Object? json) =>
    json is Map<String, Object?> ? json : _refuse(json);

String _text(Object? json) => json is String ? json : _refuse(json);

Map<String, V> _map<V>(Object? json) => {
  for (final MapEntry(:key, :value) in _object(json).entries)
    key: value is V ? value : _refuse(value),
};

Map<String, String> _eachOnce(Map<String, String> accounts) =>
    accounts.values.toSet().length == accounts.length
    ? accounts
    : _refuse(accounts);

const _none = <String, Object?>{};

/// One step only: the account that stands for others is one with none.
Map<String, String> _flat(Map<String, String> joined) =>
    joined.values.any(joined.containsKey) ? _refuse(joined) : joined;

Map<String, int> _small(Map<String, int> balances) =>
    balances.values.every((one) => one.abs() <= largestAmount)
    ? balances
    : _refuse(balances);

List<T> _list<T>(Object? json) => [
  for (final one in json is List ? json : _refuse(json))
    if (one is T) one else _refuse(one),
];

List<Map<String, Object?>> _objects(Object? json) =>
    _list<Object?>(json).map(_object).toList();

EventKind _kindOf(Object? json) =>
    EventKind.values.asNameMap()[json] ?? _refuse(json);

Map<String, Object?> _useJson(FormerUse use) => {
  'category': use.categoryId,
  'income': use.isIncome,
};

FormerUse _useOf(Map<String, Object?> json) => (
  categoryId: json['category'] == null ? null : _text(json['category']),
  isIncome: switch (json['income']) {
    final bool isIncome => isIncome,
    final other => _refuse(other),
  },
);

Map<String, Object?> _targetJson(MovingTarget target) => switch (target) {
  ToCategory(:final id) => {'to': 'category', 'of': id},
  ToNewCategory(:final name) => {'to': 'new', 'of': name},
  ToSomeone(:final name) => {'to': 'someone', 'of': name},
  ToLoans() => {'to': 'loans'},
  ToCorrection() => {'to': 'correction'},
  ToNothing() => {'to': 'nothing'},
  ToStart() => {'to': 'start'},
};

MovingTarget _targetOf(Map<String, Object?> json) => switch (json['to']) {
  'category' => ToCategory(_text(json['of'])),
  'new' => ToNewCategory(_text(json['of'])),
  'someone' => ToSomeone(_text(json['of'])),
  'loans' => const ToLoans(),
  'correction' => const ToCorrection(),
  'nothing' => const ToNothing(),
  'start' => const ToStart(),
  final other => _refuse(other),
};
