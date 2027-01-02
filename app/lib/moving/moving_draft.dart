import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:store/store.dart';

/// What the ledger holds that the file of another app is set against.
typedef MovingGround = ({
  List<Account> accounts,
  List<Category> categories,
  List<Followed> series,
  String language,
});

/// An account of the other app.
typedef FormerAccountUse = ({
  FormerAccount account,
  Money balance,
  int count,

  /// The one here that it is. Null when it is made.
  Account? here,
});

/// An old category, and what it becomes.
typedef CategoryUse = ({
  CategoryProposal proposal,
  MovingTarget target,

  /// It may be wrong, and the user has said nothing of it.
  bool isToLookAt,
});

/// Somebody the user lent to or borrowed from, by the name they will have.
typedef MovedPerson = ({
  String name,
  Map<String, Money> given,
  Map<String, Money> taken,
  int count,
  Set<String> categoryIds,
  bool isOwed,
});

/// The parts of the file that the user can look at.
final class MovingDraft {
  /// The first look at a [file]: what is proposed, but for what the user said
  /// of it before, in [saved].
  factory of({
    required FormerFile file,
    required Day today,
    required MovingGround ground,
    String? saved,
  }) {
    final reading = readFormer(file.ledger, today: today);
    final known = <KnownCategory>[
      for (final one in ground.categories)
        if (!one.isArchived && one.system == null && one.kind != .transfer)
          (
            id: one.id!,
            name: one.nameIn(ground.language),
            seedKey: one.nameKey,
            isIncome: one.kind == .income,
          ),
    ];
    final proposals = proposeCategories(file.ledger, reading, known: known);
    MovingTarget seeded(String key) =>
        switch (known.where((one) => one.seedKey == key).firstOrNull) {
          final one? => ToCategory(one.id),
          null => const ToNothing(),
        };
    final base = MovingDraft._(
      file: file,
      today: today,
      ground: ground,
      reading: reading,
      proposals: proposals,
      mover: Mover(
        former: file.ledger,
        reading: reading,
        proposals: proposals,
        gifts: (
          given: seeded('family.gifts'),
          received: seeded('income.other_income'),
        ),
      ),
      proposedTexts: proposeTexts(
        file.ledger,
        reading,
        known: known,
        proposals: proposals,
      ),
      choices: const MovingChoices(),
      refused: const {},
      texts: const {},
      joined: _nobodyJoined,
    );
    return base._started(_Answers.read(saved));
  }

  new _({
    required this.file,
    required this.today,
    required this.ground,
    required this.reading,
    required this.proposals,
    required this._mover,
    required this._proposedTexts,
    required this.choices,
    required this._refused,
    required this._texts,
    required this._joined,
  });

  final FormerFile file;
  final Day today;
  final MovingGround ground;
  final FormerReading reading;
  final List<CategoryProposal> proposals;
  final Mover _mover;
  final Map<FormerTextKey, MovingTarget> _proposedTexts;
  final MovingChoices choices;

  /// What the user said against a proposal, such as a tick taken away: a newer
  /// backup does not tick it again.
  final Set<String> _refused;

  /// What the user said of one text. The others of the [choices] are only
  /// proposed, and follow their category.
  final Map<FormerTextKey, MovingTarget> _texts;
  final _Joined _joined;

  MovingDraft _with(
    MovingChoices choices, {
    Set<String>? refused,
    Map<FormerTextKey, MovingTarget>? texts,
    _Joined? joined,
  }) => MovingDraft._(
    file: file,
    today: today,
    ground: ground,
    reading: reading,
    proposals: proposals,
    mover: _mover,
    proposedTexts: _proposedTexts,
    choices: choices,
    refused: refused ?? _refused,
    texts: texts ?? _texts,
    joined: joined ?? _joined,
  );

  /// What was said of an older backup holds for this one, and what it has that
  /// is new is proposed. What is not here any more is asked again.
  MovingDraft _started(_Answers? saved) {
    final said = saved?.choices ?? const MovingChoices();
    final no = saved?.refused ?? const <String>{};
    final categories = {
      for (final one in ground.categories)
        if (!one.isArchived) one.id: one.kind == .income,
    };
    bool isHere(FormerUse use, MovingTarget target) =>
        target is! ToCategory || categories[target.id] == use.isIncome;
    final targets = {
      for (final MapEntry(:key, :value) in said.targets.entries)
        if (isHere(key, value)) key: value,
    };
    final texts = {
      for (final MapEntry(:key, :value) in said.texts.entries)
        if (isHere(key.use, value)) key: value,
    };
    final firm = said.copyWith(
      accounts: _accountsFrom(said.accounts, no),
      targets: targets,
      texts: _textsWith(targets, texts, no),
      // What an account holds was true on the day it was counted.
      realBalances: saved?.sha256 == file.sha256 ? null : const {},
      habitsSince: no.contains(_habits) || said.habitsSince != null
          ? null
          : () => proposeHabits(reading),
    );
    final rows = {for (final one in reading.payments) one.row.id};
    final there = {for (final one in file.ledger.repeats) one.id};
    return _with(
      firm.copyWith(
        gifts: said.gifts.intersection(rows),
        repeats: said.repeats.intersection(there),
        events: [
          for (final one in events)
            if (_saidOf(one, said.events) case final before?)
              (
                name: before.name,
                kind: before.kind,
                first: one.first,
                last: one.last,
                rowIds: {...one.rowIds},
              )
            else if (one.isSure && _events(one).intersection(no).isEmpty)
              _chosen(one),
        ],
      ),
      refused: no,
      texts: texts,
      joined: saved?.joined,
    )._ticking();
  }

  /// Where each text goes that does not go with its category: what was [said]
  /// of it, and what is proposed while the category is as it was proposed too.
  Map<FormerTextKey, MovingTarget> _textsWith(
    Map<FormerUse, MovingTarget> targets,
    Map<FormerTextKey, MovingTarget> said,
    Set<String> refused,
  ) => {
    for (final MapEntry(:key, :value) in _proposedTexts.entries)
      if (!refused.contains(_textOf(key)) &&
          (!targets.containsKey(key.use) ||
              _isAsProposed(key.use, targets[key.use]!)))
        key: value,
    ...said,
  };

  /// What is surely so now is ticked, unless the user took its tick away. It is
  /// done after each answer that these rest on: the same answers make the same
  /// draft when the file is picked again.
  MovingDraft _ticking() {
    // What is no double any more would be taken out where nobody sees it. It
    // is a loan, or a bill, before those are ticked.
    final twice = {for (final one in doubles) one.payment.row.id};
    return twice.containsAll(choices.takenOut)
        ? _ticked()
        : _with(
            choices.copyWith(takenOut: choices.takenOut.intersection(twice)),
          )._ticked();
  }

  MovingDraft _ticked() => _with(
    choices.copyWith(
      gifts: {
        ...choices.gifts,
        for (final one in gifts)
          if (one.isSure && !_refused.contains(_gift(one.payment.row.id)))
            one.payment.row.id,
      },
      repeats: {
        for (final one in repeats)
          if (one.fault == null &&
              (one.isHere
                  ? _refused.contains(_twice(one.repeat.id))
                  : choices.repeats.contains(one.repeat.id) ||
                        !_refused.contains(_repeat(one.repeat.id))))
            one.repeat.id,
      },
    ),
  );

  /// Whether the texts that were proposed for the old category [use] still are
  /// when it goes to [target]: what was bought for somebody is bought for them
  /// under another name too.
  bool _isAsProposed(FormerUse use, MovingTarget target) =>
      switch (proposals.where((one) => one.use == use).firstOrNull?.target) {
        ToSomeone() => target is ToSomeone,
        ToNothing() => target is ToNothing,
        _ => false,
      };

  /// Each account goes to one that is here under the same name.
  Map<String, String> _accountsFrom(
    Map<String, String> said,
    Set<String> refused,
  ) {
    final free = {
      for (final one in ground.accounts)
        if (!one.isArchived) one.id!: one,
    };
    final found = <String, String>{};
    for (final one in file.ledger.accounts) {
      final here = free[said[one.id]];
      if (here == null || here.currency.code != one.currencyCode) continue;
      found[one.id] = here.id!;
      free.remove(here.id);
    }
    for (final one in file.ledger.accounts) {
      if (found.containsKey(one.id) || refused.contains(_account(one.id))) {
        continue;
      }
      final same = [
        for (final here in free.values)
          if (here.currency.code == one.currencyCode &&
              (formerKey(here.name) == formerKey(one.name) ||
                  formerKey(here.title) == formerKey(one.name)))
            here,
      ];
      if (same case [final here]) {
        found[one.id] = here.id!;
        free.remove(here.id);
      }
    }
    return found;
  }

  static EventChoice? _saidOf(EventProposal one, List<EventChoice> said) =>
      said.where((each) => one.rowIds.any(each.rowIds.contains)).firstOrNull;

  static EventChoice _chosen(EventProposal one) => (
    name: one.name,
    kind: one.kind,
    first: one.first,
    last: one.last,
    rowIds: {...one.rowIds},
  );

  static const _habits = 'habits';
  static String _gift(String id) => 'gift:$id';
  static String _repeat(String id) => 'repeat:$id';

  /// The user wants it although one like it is here.
  static String _twice(String id) => 'twice:$id';
  static String _account(String id) => 'account:$id';
  static String _textOf(FormerTextKey one) =>
      'text:${jsonEncode([one.use.categoryId, one.use.isIncome, one.text])}';

  /// By its rows: its name changes when another of its kind comes.
  static Set<String> _events(EventProposal one) => {
    for (final id in one.rowIds) 'event:$id',
  };

  Set<String> _refusing(Set<String> what, {required bool isOn}) =>
      isOn ? _refused.difference(what) : {..._refused, ...what};

  /// What is kept of it in the settings, to be found again with the file.
  String toAnswers() => jsonEncode({
    'sha256': file.sha256,
    'choices': choices.copyWith(texts: _texts).toJson(),
    'refused': [..._refused],
    'joined': {
      'rows': _joined.rows,
      'settled': [..._joined.settled],
    },
  });

  // What the file holds.

  late final List<FormerAccountUse> accounts = _accounts();

  List<FormerAccountUse> _accounts() {
    final counts = <String, int>{};
    void count(FormerRow row) =>
        counts[row.accountId] = (counts[row.accountId] ?? 0) + 1;
    for (final one in reading.payments) {
      if (!one.isGap) count(one.row);
    }
    for (final one in reading.moves) {
      count(one.out);
      count(one.into);
    }
    final balances = plan.balances;
    final here = {for (final one in ground.accounts) one.id: one};
    return [
      for (final one in file.ledger.accounts)
        if (balances[one.id] case final balance?)
          (
            account: one,
            balance: balance,
            count: counts[one.id] ?? 0,
            here: here[choices.accounts[one.id]],
          ),
    ];
  }

  /// The accounts here that [old] could be: of its currency, and not taken.
  List<Account> accountsFor(FormerAccount old) => [
    for (final one in ground.accounts)
      if (!one.isArchived &&
          one.currency.code == old.currencyCode &&
          (choices.accounts[old.id] == one.id ||
              !choices.accounts.containsValue(one.id)))
        one,
  ];

  late final List<CategoryUse> categories = [
    for (final one in proposals)
      (
        proposal: one,
        target: _mover.ofUse(one.use, choices),
        isToLookAt: one.isToLookAt && !choices.targets.containsKey(one.use),
      ),
  ];

  List<FormerText> textsOf(FormerUse use) => _mover.textsOf(use, choices);

  late final List<FormerPayment> loans = _mover.loans(choices);

  String? personOf(FormerPayment one) => _mover.personOf(one, choices);

  late final FormerPeople _people = proposePeople(
    file.ledger,
    loans,
    isOfPerson: (one) => _mover.isOfPerson(one, choices),
  );

  /// Those with whom most is open first. One who only gave is in no loan.
  late final List<MovedPerson> people = [
    for (final one in _everybody)
      if (one.count > 0) one,
  ];

  /// Those of the gifts too.
  late final List<MovedPerson> _everybody = _named();

  bool _isGift(FormerPayment one) => choices.gifts.contains(one.row.id);

  /// How many of the [loans] stay loans.
  late final int lent = loans.where((one) => !_isGift(one)).length;

  List<MovedPerson> _named() {
    final held = <String, List<FormerPayment>>{};
    final names = <String, String>{};
    for (final one in loans) {
      final name = personOf(one);
      if (name == null) continue;
      final key = formerKey(name);
      names[key] ??= name;
      (held[key] ??= []).add(one);
    }
    int left(List<FormerPayment> rows) {
      // The furthest of its currencies: only an order.
      final sums = <String, int>{};
      for (final one in rows.where((one) => !_isGift(one))) {
        final code = one.amount.currency.code;
        sums[code] =
            (sums[code] ?? 0) + one.amount.minor; // one currency: by code
      }
      return sums.values.fold(
        0,
        (most, one) => one.abs() > most ? one.abs() : most,
      );
    }

    final keys = held.keys.toList()
      ..sort((a, b) {
        final most = left(held[b]!).compareTo(left(held[a]!));
        return most != 0 ? most : a.compareTo(b);
      });
    return [
      for (final key in keys)
        (
          name: names[key]!,
          given: sumsOf(
            held[key]!.where((one) => one.amount.isNegative && !_isGift(one)),
          ),
          taken: sumsOf(
            held[key]!.where((one) => !one.amount.isNegative && !_isGift(one)),
          ),
          count: held[key]!.where((one) => !_isGift(one)).length,
          // Not that of a loan which named nobody: the others in it are not
          // theirs.
          categoryIds: {
            for (final one in held[key]!)
              if (_mover.isOfPerson(one, choices)) ?one.row.categoryId,
          },
          isOwed: choices.stillOwed.contains(key),
        ),
    ];
  }

  /// The names that the file has for [person], when the user said that they
  /// are one.
  List<String> namesOf(MovedPerson person) => switch (_fileNames(person)) {
    final names when names.length > 1 => names,
    _ => const [],
  };

  List<String> _fileNames(MovedPerson person) => [
    ...{
      for (final one in _people.people)
        if (one.categoryIds.any(person.categoryIds.contains))
          formerKey(one.name): one.name,
    }.values,
  ];

  /// Names that may be of one person, that nobody settled yet.
  late final List<(String, String)> alike = [
    for (final (one, other) in _people.alike)
      if (!_refused.contains(_alike(one, other)) &&
          formerKey(_nameNow(one)) != formerKey(_nameNow(other)))
        (one, other),
  ];

  static String _alike(String one, String other) => 'alike:$one:$other';

  /// The name that the person the file calls [name] has now.
  String _nameNow(String name) => _people.people
      .where((one) => one.name == name)
      .map((one) => choices.people[one.categoryIds.first] ?? name)
      .first;

  /// Nothing in the file says with whom they are. One that is a gift is with
  /// nobody.
  late final List<FormerPayment> unnamed = [
    for (final one in loans)
      if (!_isGift(one) &&
          _mover.personOf(one, choices.copyWith(rowPeople: const {})) == null)
        one,
  ];

  /// With those that the user ticked, whatever was said of a person since: a
  /// gift that is not listed could not be taken back.
  late final List<GiftProposal> gifts = _gifts();

  List<GiftProposal> _gifts() {
    final proposed = {
      for (final one in proposeGifts(loans, nameOf: personOf))
        one.payment.row.id: one,
    };
    return [
      for (final one in loans)
        if (proposed[one.row.id] case final gift?)
          gift
        else if (_isGift(one))
          (payment: one, isSure: false),
    ];
  }

  late final List<EventProposal> events = proposeEvents(file.ledger, reading);

  EventChoice? eventOf(EventProposal one) => _saidOf(one, choices.events);

  late final List<DoubleProposal> doubles = proposeDoubles(
    file.ledger,
    reading,
    someone: (one) => switch (_mover.ofUse(_mover.useOf(one), choices)) {
      ToSomeone(:final name) => name,
      _ => null,
    },
  );

  late final List<RepeatProposal> repeats = proposeRepeats(
    file.ledger,
    reading,
    isLoan: (one) => _mover.ofRepeat(one, choices) is ToLoans,
    isHere: (one, amount) => ground.series.any(
      (here) =>
          here.terms.accountId == choices.accounts[one.accountId] &&
          here.terms.price == amount,
    ),
  );

  late final MovingPlan plan = _mover.plan(
    choices,
    today: today,
    repeats: repeats,
  );

  MovingFile toWrite() => (
    name: file.name,
    sha256: file.sha256,
    former: file.ledger,
    reading: reading,
    plan: plan,
    choices: choices,
  );

  // What the user says.

  /// The account [old] is [here], or is made when that is null.
  MovingDraft withAccount(String old, String? here) => _with(
    choices.copyWith(
      accounts: {
        for (final MapEntry(:key, :value) in choices.accounts.entries)
          if (key != old) key: value,
        old: ?here,
      },
    ),
    refused: _refusing({_account(old)}, isOn: here != null),
  )._ticking();

  /// What the user says of a whole old category goes before what was only
  /// proposed for a text of it, not before what they said of one.
  MovingDraft withTarget(FormerUse use, MovingTarget target) {
    final targets = {...choices.targets, use: target};
    return _with(
      choices.copyWith(
        targets: targets,
        texts: _textsWith(targets, _texts, _refused),
      ),
    )._ticking();
  }

  /// What is to be looked at is as it should be.
  MovingDraft withAllSeen() => _with(
    choices.copyWith(
      targets: {
        ...choices.targets,
        for (final one in categories)
          if (one.isToLookAt) one.proposal.use: one.target,
      },
    ),
  );

  /// With null, the text goes where its category does.
  MovingDraft withText(FormerTextKey text, MovingTarget? target) {
    final texts = {
      for (final MapEntry(:key, :value) in _texts.entries)
        if (key != text) key: value,
      text: ?target,
    };
    // What was proposed for it does not come back.
    final refused = _refusing({_textOf(text)}, isOn: target != null);
    return _with(
      choices.copyWith(texts: _textsWith(choices.targets, texts, refused)),
      refused: refused,
      texts: texts,
    )._ticking();
  }

  MovingDraft withOwed(String person, {required bool isOwed}) {
    final key = formerKey(person);
    return _with(
      choices.copyWith(
        stillOwed: isOwed
            ? {...choices.stillOwed, key}
            : choices.stillOwed.difference({key}),
      ),
      // That is said of each name they have.
      joined: (
        rows: _joined.rows,
        settled: _joined.settled.difference(switch (_everybody.where(
          (one) => formerKey(one.name) == key,
        )) {
          final found when found.isNotEmpty => _keysOf(found.first),
          _ => {key},
        }),
      ),
    );
  }

  /// Every name that [person] has, or has in the file.
  Set<String> _keysOf(MovedPerson person) => {
    formerKey(person.name),
    for (final name in _fileNames(person)) formerKey(name),
  };

  /// What is to be remembered of two people that become one.
  _Joined _joining(MovedPerson one, MovedPerson other) {
    String nameOf(MovedPerson person, String said) =>
        switch (_fileNames(person)) {
          [final name] => name,
          _ => said,
        };
    return (
      rows: {
        for (final MapEntry(:key, :value) in choices.rowPeople.entries)
          for (final person in [one, other])
            if (formerKey(value) == formerKey(person.name))
              key: nameOf(person, value),
        ..._joined.rows,
      },
      settled: {
        ..._joined.settled,
        if (one.isOwed != other.isOwed) ..._keysOf(one.isOwed ? other : one),
      },
    );
  }

  /// Everything of [person] is of somebody called [name].
  MovingDraft withName(MovedPerson person, String name) {
    final was = formerKey(person.name);
    final other = _everybody
        .where((one) => formerKey(one.name) == formerKey(name))
        .firstOrNull;
    return _with(
      choices.copyWith(
        people: {
          ...choices.people,
          for (final id in person.categoryIds) id: name,
        },
        rowPeople: {
          for (final MapEntry(:key, :value) in choices.rowPeople.entries)
            key: formerKey(value) == was ? name : value,
        },
        stillOwed: {
          for (final one in choices.stillOwed)
            if (one != was) one,
          if (person.isOwed) formerKey(name),
        },
      ),
      joined: other == null || formerKey(name) == was
          ? null
          : _joining(person, other),
    );
  }

  /// Whether the two names are one person.
  MovingDraft withAlike(String one, String other, {required bool isOne}) {
    if (!isOne) {
      return _with(choices, refused: {..._refused, _alike(one, other)});
    }
    final name = _nameNow(one);
    final was = formerKey(_nameNow(other));
    return withName(
      _everybody.firstWhere((each) => formerKey(each.name) == was),
      name,
    );
  }

  /// [person] is as many as the file has names for them, each under their own,
  /// and as they were before the user said that they are one.
  MovingDraft withSeparated(MovedPerson person) {
    final ids = person.categoryIds;
    final own = formerKey(person.name);
    final rows = {
      for (final MapEntry(:key, :value) in choices.rowPeople.entries)
        key: formerKey(value) == own ? _joined.rows[key] ?? value : value,
    };
    final keys = {
      for (final name in namesOf(person)) formerKey(name),
      for (final MapEntry(:key, :value) in choices.rowPeople.entries)
        if (formerKey(value) == own) formerKey(rows[key]!),
    };
    return _with(
      choices.copyWith(
        people: {
          for (final MapEntry(:key, :value) in choices.people.entries)
            if (!ids.contains(key)) key: value,
        },
        rowPeople: rows,
        stillOwed: {
          for (final one in choices.stillOwed)
            if (one != own) one,
          if (person.isOwed) ...keys.difference(_joined.settled),
        },
      ),
      joined: (
        rows: {
          for (final MapEntry(:key, :value) in _joined.rows.entries)
            if (rows[key] != value) key: value,
        },
        settled: _joined.settled.difference({own, ...keys}),
      ),
    )._ticking();
  }

  MovingDraft withRowPerson(String rowId, String name) => _with(
    choices.copyWith(rowPeople: {...choices.rowPeople, rowId: name}),
    joined: (
      rows: {
        for (final MapEntry(:key, :value) in _joined.rows.entries)
          if (key != rowId) key: value,
      },
      settled: _joined.settled,
    ),
  );

  MovingDraft withGift(String rowId, {required bool isOn}) => _with(
    choices.copyWith(gifts: _turned(choices.gifts, {rowId}, isOn: isOn)),
    refused: _refusing({_gift(rowId)}, isOn: isOn),
  );

  /// With a [name] when it is not the one of the file.
  MovingDraft withEvent(
    EventProposal one, {
    required bool isOn,
    String? name,
  }) => _with(
    choices.copyWith(
      events: [
        for (final each in choices.events)
          if (!one.rowIds.any(each.rowIds.contains)) each,
        if (isOn)
          (
            name: name ?? eventOf(one)?.name ?? one.name,
            kind: one.kind,
            first: one.first,
            last: one.last,
            rowIds: {...one.rowIds},
          ),
      ],
    ),
    refused: _refusing(_events(one), isOn: isOn),
  );

  MovingDraft withTakenOut(Iterable<String> rowIds, {required bool isOn}) =>
      _with(
        choices.copyWith(
          takenOut: _turned(choices.takenOut, rowIds, isOn: isOn),
        ),
      )._ticking();

  MovingDraft withRepeat(String id, {required bool isOn}) => _with(
    choices.copyWith(repeats: _turned(choices.repeats, {id}, isOn: isOn)),
    refused: isOn
        ? {
            ..._refused.difference({_repeat(id)}),
            if (repeats.any((one) => one.repeat.id == id && one.isHere))
              _twice(id),
          }
        : {
            ..._refused.difference({_twice(id)}),
            _repeat(id),
          },
  );

  MovingDraft withHabits(Day? since) => _with(
    choices.copyWith(habitsSince: () => since),
    refused: _refusing({_habits}, isOn: since != null),
  );

  /// What the account [old] really holds. Null when it holds what its rows
  /// come to.
  MovingDraft withRealBalance(String old, Money? real) => _with(
    choices.copyWith(
      realBalances: {
        for (final MapEntry(:key, :value) in choices.realBalances.entries)
          if (key != old) key: value,
        old: ?real?.minor,
      },
    ),
  );

  static Set<String> _turned(
    Set<String> held,
    Iterable<String> ids, {
    required bool isOn,
  }) => isOn ? {...held, ...ids} : held.difference({...ids});
}

/// What is undone when people that were made one are several again: the names
/// that loans had, by their row, and the keys of those with whom it was over
/// while it was not with another.
typedef _Joined = ({Map<String, String> rows, Set<String> settled});

const _Joined _nobodyJoined = (rows: {}, settled: {});

/// What was kept of the last draft.
final class _Answers {
  const new(this.sha256, this.choices, this.refused, this.joined);

  /// Null when nothing was kept, or when it cannot be read: the user says it
  /// again.
  static _Answers? read(String? kept) {
    if (kept == null || kept.isEmpty) return null;
    try {
      final json = jsonDecode(kept);
      if (json case {
        'sha256': final String sha256,
        'choices': final Map<String, Object?> choices,
        'refused': final List<Object?> refused,
        'joined': {
          'rows': final Map<String, Object?> rows,
          'settled': final List<Object?> settled,
        },
      }) {
        return _Answers(
          sha256,
          .of(choices),
          {
            for (final one in refused)
              if (one is String) one,
          },
          (
            rows: {
              for (final MapEntry(:key, :value) in rows.entries)
                if (value is String) key: value,
            },
            settled: {...settled.whereType<String>()},
          ),
        );
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  final String sha256;
  final MovingChoices choices;
  final Set<String> refused;
  final _Joined joined;
}
