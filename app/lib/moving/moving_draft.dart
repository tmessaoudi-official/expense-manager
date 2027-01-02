import 'dart:convert';

import 'package:engines/engines.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:store/store.dart';

/// What the ledger holds that the file of another app is set against.
typedef MovingGround = ({
  List<Account> accounts,
  List<Category> categories,
  List<Followed> series,

  /// What is open here with people.
  List<LoansOf> loans,

  /// The accounts here that an import before this one made or took, by what
  /// they are in the file: the user may have given them other names since.
  Map<String, String> known,

  /// The names here of those that it wrote, by what in the file says that it
  /// is them (see [Mover.whoOf]).
  Map<String, String> people,
  String language,
});

/// An account of the other app, or several that are made one.
typedef FormerAccountUse = ({
  /// The one that stands for all of them.
  FormerAccount account,

  /// The one it will have when it is made.
  String name,
  AccountType type,
  Money balance,
  int count,

  /// The one here that it is. Null when it is made.
  Account? here,

  /// The names of all, when they are several.
  List<String> names,
});

/// An account of the other app that is not brought in.
typedef FormerAccountLeft = ({
  FormerAccount account,
  String name,
  Money balance,

  /// Left out because it is closed there, not by the user.
  bool isClosed,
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

/// An event to make, or that could be: of one proposal, or of several that the
/// user made one.
typedef EventUse = ({
  List<EventProposal> of,
  String name,
  EventKind kind,
  Day first,
  Day last,
  Set<String> rowIds,
  bool isOn,
});

/// The parts of the file that the user can look at.
final class MovingDraft {
  /// The first look at a [file]: what is proposed, but for what the user said
  /// of it before, in [saved].
  factory of({
    required FormerFile file,
    required Day today,
    required DateTime now,
    required MovingGround ground,
    String? saved,
  }) {
    final answers = _Answers.read(saved);
    // What was still to come when it was first read is not written later: who
    // picks it again after a month here would have that month twice.
    final readAt = switch (answers?.readAt[file.sha256]) {
      final first? when first.isBefore(now) => first,
      _ => now,
    };
    final readOn = readAt.toLocal();
    final day = Day(readOn.year, readOn.month, readOn.day);
    final reading = readFormer(file.ledger, today: day < today ? day : today);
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
      readAt: {...?answers?.readAt, file.sha256: readAt},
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
    return base._started(answers);
  }

  new _({
    required this.file,
    required this.today,
    required this._readAt,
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

  /// When each file was first read, by its sum.
  final Map<String, DateTime> _readAt;
  final MovingGround ground;
  final FormerReading reading;
  final List<CategoryProposal> proposals;
  final Mover _mover;
  final Map<FormerTextKey, MovingTarget> _proposedTexts;
  final MovingChoices choices;

  /// What the user said against a proposal, such as a tick taken away: a newer
  /// backup does not tick it again. Or for one that is proposed without a tick.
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
    Set<String>? except,
  }) {
    // Who is here already is called what they are called here, whatever the
    // page says: a debt would be there twice.
    final named = _mover.withPeopleHere(
      ground.people,
      choices,
      except: _others(except ?? refused ?? _refused),
    );
    final (:rows, :settled) = joined ?? _joined;
    return MovingDraft._(
      file: file,
      today: today,
      readAt: _readAt,
      ground: ground,
      reading: reading,
      proposals: proposals,
      mover: _mover,
      proposedTexts: _proposedTexts,
      choices: named,
      refused: refused ?? _refused,
      texts: texts ?? _texts,
      joined: (
        // The user said who such a loan was with, and the file does not.
        rows: {
          for (final MapEntry(:key, :value) in choices.rowPeople.entries)
            if (named.rowPeople[key] != value) key: value,
          ...rows,
        },
        settled: settled,
      ),
    );
  }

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
    // What was true on the day it was said, of that backup, is asked again.
    final isOld = saved?.sha256 != file.sha256 || saved?.day != '$today';
    final there = {for (final one in file.ledger.accounts) one.id};
    final joined = {
      for (final MapEntry(:key, :value) in said.joined.entries)
        if (there.contains(key) && there.contains(value)) key: value,
    };
    final firm = said.copyWith(
      accounts: _accountsFrom(said.accounts, no, joined),
      joined: joined,
      targets: targets,
      texts: _textsWith(targets, texts, no),
      realBalances: isOld ? const {} : null,
      owedInAll: isOld ? const {} : null,
      habitsSince: no.contains(_habits) || said.habitsSince != null
          ? null
          : () => proposeHabits(reading),
    );
    final rows = {for (final one in reading.payments) one.row.id};
    return _with(
      firm.copyWith(
        gifts: said.gifts.intersection(rows),
        events: _eventsFrom(said.events, no),
      ),
      refused: no,
      texts: texts,
      joined: saved?.joined,
    )._ticking();
  }

  /// The events that were [said], with the rows that they have now, and those
  /// that are sure.
  List<EventChoice> _eventsFrom(List<EventChoice> said, Set<String> refused) {
    final made = <List<EventProposal>>[];
    final by = <EventChoice, List<EventProposal>>{};
    final chosen = <EventChoice?>[];
    for (final one in _proposedEvents) {
      final before = _saidOf(one, said);
      if (before == null) {
        if (!one.isSure || _events(one).intersection(refused).isNotEmpty) {
          continue;
        }
      } else if (by[before] case final held?) {
        held.add(one);
        continue;
      }
      final own = [one];
      if (before != null) by[before] = own;
      made.add(own);
      chosen.add(before);
    }
    return [
      for (final (at, some) in made.indexed)
        _chosen(some, name: chosen[at]?.name, kind: chosen[at]?.kind),
    ];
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
    // A clean start writes none of them: what was said waits for the other way
    // in.
    if (isClean) return _ticked();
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
          if (one.fault == null && _isWanted(one)) one.repeat.id,
      },
    ),
  );

  /// A clean start ticks nothing that comes back. Else one is ticked, but for
  /// the one that is here already, or whose category is removed.
  bool _isWanted(RepeatProposal one) {
    final id = one.repeat.id;
    if (isClean) return _refused.contains(_clean(id));
    return _isProposed(one)
        ? !_refused.contains(_repeat(id))
        : _refused.contains(_twice(id));
  }

  bool _isProposed(RepeatProposal one) =>
      !one.isHere && _mover.ofRepeat(one.repeat, choices) is! ToStart;

  /// Whether each account starts from what it holds today, with no row.
  bool get isClean => choices.door == .clean;

  /// Whether the texts that were proposed for the old category [use] still are
  /// when it goes to [target]: what was bought for somebody is bought for them
  /// under another name too.
  bool _isAsProposed(FormerUse use, MovingTarget target) =>
      switch (proposals.where((one) => one.use == use).firstOrNull?.target) {
        ToSomeone() => target is ToSomeone,
        ToNothing() => target is ToNothing,
        _ => false,
      };

  /// Each account goes to the one here that it was before, or that has its
  /// name.
  Map<String, String> _accountsFrom(
    Map<String, String> said,
    Set<String> refused,
    Map<String, String> joined,
  ) {
    final free = {
      for (final one in ground.accounts)
        if (!one.isArchived) one.id!: one,
    };
    final found = <String, String>{};
    final roots = [
      for (final one in file.ledger.accounts)
        if (!joined.containsKey(one.id)) one,
    ];
    void find(Iterable<String?> Function(FormerAccount) ids) {
      for (final one in roots) {
        if (found.containsKey(one.id)) continue;
        final here = ids(one).map((id) => free[id]).nonNulls.firstOrNull;
        if (here == null || here.currency.code != one.currencyCode) continue;
        found[one.id] = here.id!;
        free.remove(here.id);
      }
    }

    find((one) => [said[one.id]]);
    roots.removeWhere((one) => refused.contains(_account(one.id)));
    find(
      (one) => [
        ground.known[one.id],
        for (final MapEntry(:key, :value) in joined.entries)
          if (value == one.id) ground.known[key],
      ],
    );
    for (final one in roots) {
      if (found.containsKey(one.id)) continue;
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

  static EventChoice _chosen(
    List<EventProposal> some, {
    String? name,
    EventKind? kind,
  }) => (
    name: name ?? some.first.name,
    kind: kind ?? some.first.kind,
    first: some.map((one) => one.first).reduce((a, b) => a < b ? a : b),
    last: some.map((one) => one.last).reduce((a, b) => a > b ? a : b),
    rowIds: {for (final one in some) ...one.rowIds},
  );

  static const _habits = 'habits';
  static String _gift(String id) => 'gift:$id';
  static String _repeat(String id) => 'repeat:$id';

  /// The user wants it although it is not ticked by itself.
  static String _twice(String id) => 'twice:$id';
  static String _clean(String id) => 'clean:$id';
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
    'day': '$today',
    'read_at': {
      for (final MapEntry(:key, :value) in _readAt.entries)
        key: value.millisecondsSinceEpoch,
    },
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
    void count(FormerRow row) {
      final root = _mover.rootOf(row.accountId, choices);
      counts[root] = (counts[root] ?? 0) + 1;
    }

    for (final one in reading.payments) {
      if (!one.isGap) count(one.row);
    }
    for (final one in reading.moves) {
      // Between two that are one, nothing moves.
      if (_mover.rootOf(one.out.accountId, choices) ==
          _mover.rootOf(one.into.accountId, choices)) {
        continue;
      }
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
            name: _nameOf(one),
            type: choices.accountTypes[one.id] ?? one.kind.type,
            balance: balance,
            count: counts[one.id] ?? 0,
            here: here[choices.accounts[one.id]],
            names: switch (_membersOf(one.id)) {
              final some when some.length > 1 => [
                for (final each in some) each.name,
              ],
              _ => const [],
            },
          ),
    ];
  }

  String _nameOf(FormerAccount one) =>
      choices.accountNames[one.id] ?? one.name.trim();

  /// The old accounts that are one with [root], itself first.
  List<FormerAccount> _membersOf(String root) => [
    for (final isRoot in const [true, false])
      for (final one in file.ledger.accounts)
        if (reading.currencies.containsKey(one.id) &&
            (one.id == root) == isRoot &&
            _mover.rootOf(one.id, choices) == root)
          one,
  ];

  /// Those that are not brought in: the ones that hold something first.
  late final List<FormerAccountLeft> leftAccounts = _leftAccounts();

  List<FormerAccountLeft> _leftAccounts() {
    final balances = reading.balances;
    final found = <FormerAccountLeft>[
      for (final one in file.ledger.accounts)
        if (reading.currencies[one.id] case final currency?
            when _mover.rootOf(one.id, choices) == one.id &&
                _mover.accountOf(one.id, choices) == null)
          (
            account: one,
            name: _nameOf(one),
            balance: .sum([
              for (final each in _membersOf(one.id)) balances[each.id]!,
            ], currency),
            isClosed: !choices.left.contains(one.id),
          ),
    ];
    return [
      for (final isEmpty in const [false, true])
        for (final one in found)
          if (one.balance.isZero == isEmpty) one,
    ];
  }

  bool _isIn(String? account) => _mover.accountOf(account, choices) != null;

  /// The accounts here that [old] could be: of its currency, and not taken by
  /// one that is brought in.
  List<Account> accountsFor(FormerAccount old) {
    final taken = {
      for (final MapEntry(:key, :value) in choices.accounts.entries)
        if (key != old.id && _isIn(key)) value,
    };
    return [
      for (final one in ground.accounts)
        if (!one.isArchived &&
            one.currency.code == old.currencyCode &&
            !taken.contains(one.id))
          one,
    ];
  }

  /// Those of which a row is brought in. What is removed is among them, with
  /// its [ToStart].
  late final List<CategoryUse> categories = _categories();

  List<CategoryUse> _categories() {
    final used = {
      for (final one in reading.payments)
        if (!one.isCorrection && _isIn(one.row.accountId)) _mover.useOf(one),
    };
    return [
      for (final one in proposals)
        if (used.contains(one.use))
          (
            proposal: one,
            target: _mover.ofUse(one.use, choices),
            isToLookAt: one.isToLookAt && !choices.targets.containsKey(one.use),
          ),
    ];
  }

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
      if (one.count > 0 && !_isLeft(one.name)) one,
  ];

  /// Those that the user removed.
  late final List<MovedPerson> leftPeople = [
    for (final one in _everybody)
      if (_isLeft(one.name)) one,
  ];

  bool _isLeft(String? name) =>
      name != null && choices.leftPeople.contains(formerKey(name));

  /// What is open here with somebody called [name], by currency: above zero,
  /// they owe the user.
  Map<String, Money> openWith(String name) => {
    for (final one in ground.loans)
      if (formerKey(one.name) == formerKey(name) && !one.trail.now.isZero)
        one.currency.code: one.trail.now,
  };

  /// What the file says is between the user and [name], by currency, whatever
  /// the user said of it since.
  Map<String, Money> owedInFile(String name) =>
      _mover
          .plan(choices.copyWith(owedInAll: const {}), today: today)
          .owed[name] ??
      const {};

  /// Those of a clean start with whom something is open here too: what is owed
  /// in all is the user's to say.
  late final List<MovedPerson> unsaid = [
    if (isClean)
      for (final one in people)
        if (one.isOwed &&
            openWith(one.name).keys.any(
              (code) => choices.owedInAll[formerKey(one.name)]?[code] == null,
            ))
          one,
  ];

  /// Those of the gifts too.
  late final List<MovedPerson> _everybody = _named();

  bool _isGift(FormerPayment one) => choices.gifts.contains(one.row.id);

  /// How many of the [loans] stay loans.
  late final int lent = loans
      .where((one) => !_isGift(one) && !_isLeft(personOf(one)))
      .length;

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
          !_isLeft(_nameNow(one)) &&
          !_isLeft(_nameNow(other)) &&
          canJoin([_nameNow(one), _nameNow(other)]) &&
          formerKey(_nameNow(one)) != formerKey(_nameNow(other)))
        (one, other),
  ];

  /// Whether one of the [gifts] was on an account that is not brought in.
  late final bool isGiftLeft = gifts.any(
    (one) => !_isIn(one.payment.row.accountId),
  );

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
  /// gift that is not listed could not be taken back. Those of an account that
  /// is not brought in too: what was lent from it is still lent.
  late final List<GiftProposal> gifts = _gifts();

  List<GiftProposal> _gifts() {
    final proposed = {
      for (final one in proposeGifts(loans, nameOf: personOf))
        one.payment.row.id: one,
    };
    return [
      for (final one in loans)
        if (_isLeft(personOf(one)))
          ...const <GiftProposal>[]
        else if (proposed[one.row.id] case final gift?)
          gift
        else if (_isGift(one))
          (payment: one, isSure: false),
    ];
  }

  late final List<EventProposal> _proposedEvents = proposeEvents(
    file.ledger,
    reading,
  );

  /// One line for each event to make, and for each that is only proposed.
  late final List<EventUse> events = _eventUses();

  List<EventUse> _eventUses() {
    final ids = {for (final one in _proposedEvents) ...one.rowIds};
    final written = {
      for (final one in reading.payments)
        if (ids.contains(one.row.id) && _isWritten(one)) one.row.id,
    };
    final found = <EventUse>[];
    final said = <EventChoice>{};
    for (final one in _proposedEvents) {
      final choice = _saidOf(one, choices.events);
      if (choice != null && !said.add(choice)) continue;
      final (:name, :kind, :first, :last, :rowIds) = choice ?? _chosen([one]);
      // Nothing of it is brought in: it would be an event of no expense.
      if (!rowIds.any(written.contains)) continue;
      found.add((
        of: choice == null
            ? [one]
            : [
                for (final each in _proposedEvents)
                  if (each.rowIds.any(choice.rowIds.contains)) each,
              ],
        name: name,
        kind: kind,
        first: first,
        last: last,
        rowIds: rowIds.intersection(written),
        isOn: choice != null,
      ));
    }
    return found;
  }

  late final List<DoubleProposal> doubles = [
    for (final one in proposeDoubles(
      file.ledger,
      reading,
      someone: (one) => switch (_mover.ofUse(_mover.useOf(one), choices)) {
        ToSomeone(:final name) => name,
        _ => null,
      },
    ))
      if (_isWritten(one.payment)) one,
  ];

  /// Whether the whole history would write it.
  bool _isWritten(FormerPayment one) =>
      _isIn(one.row.accountId) &&
      switch (_mover.targetOf(one, choices)) {
        ToStart() => false,
        ToLoans() => !_isLeft(personOf(one)),
        _ => true,
      };

  late final List<RepeatProposal> repeats = [
    for (final one in proposeRepeats(
      file.ledger,
      reading,
      isLoan: (one) => _mover.ofRepeat(one, choices) is ToLoans,
      isHere: (one, amount) => ground.series.any(
        (here) =>
            here.terms.accountId ==
                choices.accounts[_mover.accountOf(one.accountId, choices)] &&
            here.terms.price == amount,
      ),
    ))
      if (one.fault == .badAccount || _mover.canRepeat(one.repeat, choices))
        one,
  ];

  String repeatName(FormerRepeat one) =>
      choices.repeatNames[one.id] ?? one.text.trim();

  late final MovingPlan plan = _mover.plan(
    choices,
    today: today,
    repeats: repeats,
  );

  MovingFile toWrite() => (
    name: file.name,
    sha256: file.sha256,
    readAt: _readAt[file.sha256]!,
    former: file.ledger,
    reading: reading,
    plan: plan,
    choices: choices,
  );

  // What the user says.

  /// The way in. What was said of the other one is kept.
  MovingDraft withDoor(MovingDoor door) =>
      _with(choices.copyWith(door: door))._ticking();

  /// The account [old] is [here], or is made when that is null.
  MovingDraft withAccount(String old, String? here) => _with(
    choices.copyWith(
      accounts: {
        for (final MapEntry(:key, :value) in choices.accounts.entries)
          // One that is not brought in had it.
          if (key != old && value != here) key: value,
        old: ?here,
      },
    ),
    refused: _refusing({_account(old)}, isOn: here != null),
  )._ticking();

  MovingDraft withAccountName(String old, String name) => _with(
    choices.copyWith(accountNames: {...choices.accountNames, old: name}),
  );

  MovingDraft withAccountType(String old, AccountType type) => _with(
    choices.copyWith(accountTypes: {...choices.accountTypes, old: type}),
  );

  /// The accounts [olds] are one, called [name] when it is made. They are all
  /// of one currency.
  MovingDraft withAccountsJoined(Iterable<String> olds, {String? name}) {
    final some = olds.toSet();
    final root =
        some.where(choices.accounts.containsKey).firstOrNull ?? some.first;
    final others = some.difference({root});
    return _with(
      choices.copyWith(
        joined: {
          for (final MapEntry(:key, :value) in choices.joined.entries)
            if (key != root) key: others.contains(value) ? root : value,
          for (final one in others) one: root,
        },
        accounts: _without(choices.accounts, others),
        accountNames: {..._without(choices.accountNames, others), root: ?name},
        accountTypes: _without(choices.accountTypes, others),
        // What one held is not what all of them hold.
        realBalances: _without(choices.realBalances, some),
        left: choices.left.difference(some),
        taken: choices.taken.difference(others),
      ),
    )._ticking();
  }

  /// Those that are one with [root] are several again, each as in the file.
  MovingDraft withAccountsSeparated(String root) {
    final joined = {
      for (final MapEntry(:key, :value) in choices.joined.entries)
        if (value != root) key: value,
    };
    return _with(
      choices.copyWith(
        joined: joined,
        accounts: _accountsFrom(choices.accounts, _refused, joined),
        accountNames: _without(choices.accountNames, {root}),
        realBalances: _without(choices.realBalances, {root}),
      ),
    )._ticking();
  }

  /// Whether [olds] stay out. One that is closed there is taken in all the same
  /// when the user says so.
  MovingDraft withAccountsLeft(Iterable<String> olds, {required bool isLeft}) =>
      _with(
        choices.copyWith(
          left: _turned(choices.left, olds, isOn: isLeft),
          taken: _turned(choices.taken, [
            for (final one in olds)
              if (isLeft || _mover.isClosed(one, choices)) one,
          ], isOn: !isLeft),
        ),
      )._freed(olds)._ticking();

  /// One that comes back does not take the account here that another one got
  /// while it was out.
  MovingDraft _freed(Iterable<String> olds) => _with(
    choices.copyWith(
      accounts: {
        for (final MapEntry(:key, :value) in choices.accounts.entries)
          if (!olds.contains(key) ||
              !choices.accounts.entries.any(
                (one) => one.key != key && one.value == value,
              ))
            key: value,
      },
    ),
  );

  static Map<String, V> _without<V>(Map<String, V> held, Set<String> keys) => {
    for (final MapEntry(:key, :value) in held.entries)
      if (!keys.contains(key)) key: value,
  };

  /// What the user says of a whole old category goes before what was only
  /// proposed for a text of it, not before what they said of one.
  MovingDraft withTarget(FormerUse use, MovingTarget target) =>
      withTargets([use], target);

  /// The old categories [uses] become one, or are removed with [ToStart]. With
  /// null, each is as it was proposed.
  MovingDraft withTargets(Iterable<FormerUse> uses, MovingTarget? target) {
    final targets = {
      for (final MapEntry(:key, :value) in choices.targets.entries)
        if (!uses.contains(key)) key: value,
      if (target != null)
        for (final use in uses) use: target,
    };
    return _with(
      choices.copyWith(
        targets: targets,
        texts: _textsWith(targets, _texts, _refused),
      ),
      refused: _refusing({
        for (final use in uses) _other(Mover.whoOfUse(use)),
      }, isOn: target is! ToSomeone),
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
    final refused = {
      ..._refusing({_textOf(text)}, isOn: target != null),
    };
    final who = _other(Mover.whoOfText(text));
    target is ToSomeone ? refused.add(who) : refused.remove(who);
    return _with(
      choices.copyWith(texts: _textsWith(choices.targets, texts, refused)),
      refused: refused,
      texts: texts,
    )._ticking();
  }

  /// What is between the user and [person] today in all, here included. With
  /// null, it is what the file says.
  MovingDraft withOwedInAll(String person, String currencyCode, Money? sum) {
    final key = formerKey(person);
    final said = choices.owedInAll[key] ?? const <String, int>{};
    return _with(
      choices.copyWith(
        owedInAll: {
          ..._without(choices.owedInAll, {key}),
          key: {
            ..._without(said, {currencyCode}),
            currencyCode: ?sum?.minor,
          },
        },
      ),
    );
  }

  /// Whether nothing of those called [names] is brought in.
  MovingDraft withPeopleLeft(Iterable<String> names, {required bool isLeft}) =>
      _with(
        choices.copyWith(
          leftPeople: _turned(
            choices.leftPeople,
            names.map(formerKey),
            isOn: isLeft,
          ),
        ),
      )._ticking();

  MovingDraft withOwed(String person, {required bool isOwed}) {
    final key = formerKey(person);
    return _with(
      choices.copyWith(
        stillOwed: isOwed
            ? {...choices.stillOwed, key}
            : choices.stillOwed.difference({key}),
        // That is said of all of them.
        settledParts: choices.settledParts.difference({
          for (final one in _everybody)
            if (formerKey(one.name) == key) ..._whoOf(one),
        }),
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

  /// Whether an import before this one wrote [person], and they are here
  /// still: their name is the one that they have here.
  bool isHere(MovedPerson person) => _whoOf(person).any(_isKnown);

  bool _isKnown(String who) =>
      ground.people.containsKey(who) && !_refused.contains(_other(who));

  /// Whether a part of what was with [person], who still owes or is owed, is
  /// settled: that of somebody they were made one with.
  bool isPartSettled(MovedPerson person) =>
      person.isOwed && _whoOf(person).any(choices.settledParts.contains);

  Set<String> _whoOf(MovedPerson person) => {
    for (final one in loans)
      if (_mover.whoOf(one, choices) case (:final id, :final name?)
          when formerKey(name) == formerKey(person.name))
        id,
  };

  /// What the user said is somebody else than who is here for the part [who]
  /// of the file.
  static String _other(String who) => '$_otherMark$who';

  static const _otherMark = 'who:';

  static Set<String> _others(Set<String> refused) => {
    for (final one in refused)
      if (one.startsWith(_otherMark)) one.substring(_otherMark.length),
  };

  /// What is kept once it was brought in: whoever undoes it to change one
  /// answer does not give the others again. Not what was only true before it.
  MovingDraft get written => _with(
    choices.copyWith(realBalances: const {}, owedInAll: const {}),
    refused: {
      for (final one in _refused)
        if (!one.startsWith(_otherMark)) one,
    },
    // What this was read with is of before: the next one knows them.
    except: _refused,
  );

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
        // Who is given the name of somebody who was removed is not.
        leftPeople: choices.leftPeople.difference({was, formerKey(name)}),
        owedInAll: _without(choices.owedInAll, {was, formerKey(name)}),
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
    MovedPerson named(String name) {
      final key = formerKey(_nameNow(name));
      return _everybody.firstWhere((each) => formerKey(each.name) == key);
    }

    // Whoever is here keeps their name all the same: see [_with].
    return withName(named(other), _nameNow(one));
  }

  /// The one of [names] that stays when they become one person: that of who is
  /// here. Null when the user chooses it.
  String? nameOfHere(Iterable<String> names) =>
      names.where(_isNameHere).firstOrNull;

  /// Whether those called [names] can be one: whoever is two people here is
  /// made one here.
  bool canJoin(Iterable<String> names) => names.where(_isNameHere).length < 2;

  bool _isNameHere(String name) => _everybody
      .where((one) => formerKey(one.name) == formerKey(name))
      .any(isHere);

  /// [person] is as many as the file has names for them, each under their own,
  /// and as they were before the user said that they are one. Who is here stays
  /// one of them: the one of their name, or else the first that came in before.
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
    final parts = {
      for (final one in loans)
        if (_mover.whoOf(one, choices) case (:final id, :final name?)
            when formerKey(name) == own)
          id: formerKey(
            rows[one.row.id] ??
                _people.people
                    .where(
                      (each) => each.categoryIds.contains(one.row.categoryId),
                    )
                    .firstOrNull
                    ?.name ??
                // Only one text of it is a loan: it is nobody in the file.
                person.name,
          ),
    };
    final known = {
      for (final MapEntry(:key, :value) in parts.entries)
        if (_isKnown(key)) value,
    };
    final stays = parts.containsValue(own) ? own : known.firstOrNull;
    final settled = {
      for (final name in parts.values)
        if (parts.entries
            .where((one) => one.value == name)
            .every((one) => choices.settledParts.contains(one.key)))
          name,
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
          if (person.isOwed)
            ...keys.difference({..._joined.settled, ...settled}),
        },
        owedInAll: _without(choices.owedInAll, {own}),
      ),
      refused: {
        ..._refused,
        for (final MapEntry(:key, :value) in parts.entries)
          if (_isKnown(key) && value != stays) _other(key),
      },
      joined: (
        rows: {
          for (final MapEntry(:key, :value) in _joined.rows.entries)
            if (rows[key] != value) key: value,
        },
        settled: _joined.settled.difference({own, ...keys}),
      ),
    )._ticking();
  }

  /// The loan [rowId] was with [name], and nobody else.
  MovingDraft withRowPerson(String rowId, String name) => _with(
    choices.copyWith(
      rowPeople: {...choices.rowPeople, rowId: name},
      settledParts: choices.settledParts.difference({Mover.whoOfRow(rowId)}),
      leftPeople: choices.leftPeople.difference({formerKey(name)}),
      owedInAll: _without(choices.owedInAll, {formerKey(name)}),
    ),
    refused: {..._refused, _other(Mover.whoOfRow(rowId))},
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

  MovingDraft withEvent(EventUse one, {required bool isOn}) => _withEvents(
    [one],
    [if (isOn) _chosen(one.of, name: one.name, kind: one.kind)],
  );

  /// It is made when it was not yet.
  MovingDraft withEventName(EventUse one, String name) =>
      _withEvents([one], [_chosen(one.of, name: name, kind: one.kind)]);

  /// They are one event, called [name].
  MovingDraft withEventsJoined(List<EventUse> some, String name) =>
      _withEvents(some, [
        _chosen(
          [for (final one in some) ...one.of],
          name: name,
          kind: some.first.kind,
        ),
      ]);

  /// Each is as the file has it again.
  MovingDraft withEventSeparated(EventUse one) => _withEvents(
    [one],
    [
      for (final each in one.of) _chosen([each]),
    ],
  );

  MovingDraft withEventsOff(List<EventUse> some) => _withEvents(some, const []);

  MovingDraft _withEvents(List<EventUse> some, List<EventChoice> made) => _with(
    choices.copyWith(
      events: [
        for (final each in choices.events)
          if (!some.any((one) => one.rowIds.any(each.rowIds.contains))) each,
        ...made,
      ],
    ),
    refused: _refusing({
      for (final one in some)
        for (final each in one.of) ..._events(each),
    }, isOn: made.isNotEmpty),
  );

  MovingDraft withTakenOut(Iterable<String> rowIds, {required bool isOn}) =>
      _with(
        choices.copyWith(
          takenOut: _turned(choices.takenOut, rowIds, isOn: isOn),
        ),
      )._ticking();

  MovingDraft withRepeat(String id, {required bool isOn}) => _with(
    choices,
    refused: switch (repeats.where((one) => one.repeat.id == id).firstOrNull) {
      _ when isClean => _turned(_refused, {_clean(id)}, isOn: isOn),
      final one? when isOn => {
        ..._refused.difference({_repeat(id)}),
        if (!_isProposed(one)) _twice(id),
      },
      _ => {
        ..._refused.difference({_twice(id)}),
        _repeat(id),
      },
    },
  )._ticked();

  /// Those of [ids] are one, called [name]: one of them goes on, and the others
  /// are not expected. Null when none of them can.
  MovingDraft? withRepeatsJoined(Set<String> ids, String name) {
    final some = [
      for (final one in repeats)
        if (ids.contains(one.repeat.id) && one.fault == null) one.repeat.id,
    ];
    final stays =
        some.where(choices.repeats.contains).firstOrNull ?? some.firstOrNull;
    if (stays == null) return null;
    return withRepeatsOff(ids.difference({stays}))
        .withRepeat(stays, isOn: true)
        .withRepeatName(stays, name);
  }

  MovingDraft withRepeatsOff(Iterable<String> ids) =>
      ids.fold(this, (next, id) => next.withRepeat(id, isOn: false));

  MovingDraft withRepeatName(String id, String name) =>
      _with(choices.copyWith(repeatNames: {...choices.repeatNames, id: name}));

  /// The first day from which the rows teach. With null, all of them do.
  MovingDraft withHabits(Day? since) => _with(
    choices.copyWith(habitsSince: () => since, learnsNothing: false),
    refused: _refusing({_habits}, isOn: since != null),
  );

  MovingDraft withNothingLearned() =>
      _with(choices.copyWith(learnsNothing: true));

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
  const new({
    required this.sha256,
    required this.day,
    required this.readAt,
    required this.choices,
    required this.refused,
    required this.joined,
  });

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
          sha256: sha256,
          // Of the version before, which kept neither: null, and nothing.
          day: switch (json['day']) {
            final String day => day,
            _ => null,
          },
          readAt: {
            if (json['read_at'] case final Map<String, Object?> read)
              for (final MapEntry(:key, :value) in read.entries)
                if (value is int)
                  key: DateTime.fromMillisecondsSinceEpoch(value, isUtc: true),
          },
          choices: .of(choices),
          refused: {
            for (final one in refused)
              if (one is String) one,
          },
          joined: (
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

  /// The day on which they were given.
  final String? day;
  final Map<String, DateTime> readAt;
  final MovingChoices choices;
  final Set<String> refused;
  final _Joined joined;
}
