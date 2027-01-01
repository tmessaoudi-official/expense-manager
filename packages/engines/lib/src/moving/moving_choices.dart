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
    this.gifts = const {},
    this.events = const [],
    this.takenOut = const {},
    this.repeats = const {},
    this.realBalances = const {},
    this.habitsSince,
  });

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything else.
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

  /// The same but for what is given. [habitsSince] gives a day or none.
  MovingChoices copyWith({
    Map<String, String>? accounts,
    Map<FormerUse, MovingTarget>? targets,
    Map<FormerTextKey, MovingTarget>? texts,
    Map<String, String>? people,
    Map<String, String>? rowPeople,
    Set<String>? stillOwed,
    Set<String>? gifts,
    List<EventChoice>? events,
    Set<String>? takenOut,
    Set<String>? repeats,
    Map<String, int>? realBalances,
    Day? Function()? habitsSince,
  }) => MovingChoices(
    accounts: accounts ?? this.accounts,
    targets: targets ?? this.targets,
    texts: texts ?? this.texts,
    people: people ?? this.people,
    rowPeople: rowPeople ?? this.rowPeople,
    stillOwed: stillOwed ?? this.stillOwed,
    gifts: gifts ?? this.gifts,
    events: events ?? this.events,
    takenOut: takenOut ?? this.takenOut,
    repeats: repeats ?? this.repeats,
    realBalances: realBalances ?? this.realBalances,
    habitsSince: habitsSince == null ? this.habitsSince : habitsSince(),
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
};

MovingTarget _targetOf(Map<String, Object?> json) => switch (json['to']) {
  'category' => ToCategory(_text(json['of'])),
  'new' => ToNewCategory(_text(json['of'])),
  'someone' => ToSomeone(_text(json['of'])),
  'loans' => const ToLoans(),
  'correction' => const ToCorrection(),
  'nothing' => const ToNothing(),
  final other => _refuse(other),
};
