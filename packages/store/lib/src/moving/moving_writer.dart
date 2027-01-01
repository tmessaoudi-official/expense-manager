import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/account_repository.dart';
import 'package:store/src/repositories/category_repository.dart';
import 'package:store/src/repositories/entry_repository.dart';
import 'package:store/src/repositories/event_repository.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/loan_repository.dart';
import 'package:store/src/repositories/series_repository.dart';

/// What the app that asks for an import says in the user's language, and what
/// it knows of places.
final class MovingWords {
  const new({
    required this.language,
    required this.somebody,
    required this.countryOf,
  });

  final String language;

  /// Whoever was lent to without a name.
  final String somebody;
  final String Function(Currency currency) countryOf;
}

/// Writes what an import from another app brings, in the transaction of its
/// repository (`ENG-043`).
final class MovingWriter {
  new(
    this._db,
    this._change, {
    required this._batch,
    required this._former,
    required this._plan,
    required this._choices,
    required this._words,
    required this._matched,
    required this._onProgress,
  });

  final StoreDatabase _db;
  final Change _change;
  final String _batch;
  final FormerLedger _former;
  final MovingPlan _plan;
  final MovingChoices _choices;
  final MovingWords _words;

  /// The entries here that the file holds too, by what they are there.
  final Map<String, Entry> _matched;
  final void Function(int done, int all)? _onProgress;

  /// How many rows are written together. The user sees each step.
  static const _chunk = 500;

  /// Our accounts, by their identifier in the file.
  final accounts = <String, String>{};
  final _categories = <(String, bool), String>{};
  final _events = <InEvent>[];

  /// What is written of the file, by what it is there.
  final written = <String, String>{};
  int createdAccounts = 0;
  int createdCategories = 0;

  /// The days of each account of the file.
  late final Map<String, Day> _firstDays = () {
    final days = <String, Day>{};
    void see(String account, Day day) {
      final first = days[account];
      if (first == null || day < first) days[account] = day;
    }

    for (final one in _plan.payments) {
      see(one.payment.row.accountId, one.payment.day);
    }
    for (final one in _plan.moves) {
      see(one.out.accountId, one.day);
      see(one.into.accountId, one.day);
    }
    return days;
  }();

  /// What every account starts from is nothing: its rows are all it ever held.
  Future<void> writeAccounts() async {
    final repository = AccountRepository(_db);
    for (final one in _former.accounts) {
      final currency = _plan.balances[one.id]?.currency;
      // No money, or one that the app does not know: nothing of it came in.
      if (currency == null) continue;
      final first = _firstDays[one.id] ?? _change.today;
      if (_choices.accounts[one.id] case final id?) {
        await (_db.update(
          _db.accountTable,
        )..where((row) => row.id.equals(id))).write(
          AccountTableCompanion(
            openingBalanceMinor: const Value(0),
            openingDate: Value(first),
            isOpeningKnown: const Value(true),
            openingExpiresOn: const Value(null),
            updatedAt: Value(_change.at),
          ),
        );
        accounts[one.id] = id;
        continue;
      }
      accounts[one.id] = await repository.save(
        Account(
          name: one.name.trim(),
          type: switch (one.kind) {
            .current || .other => .current,
            .cash => .cash,
            .card => .card,
            .savings => .savings,
          },
          country: _words.countryOf(currency),
          opening: Money.zero(currency),
          openingDay: first,
        ),
        _change,
      );
      createdAccounts++;
    }
  }

  /// Those closed in the other app, once nothing is written on them any more.
  Future<void> closeAccounts() async {
    final repository = AccountRepository(_db);
    for (final one in _former.accounts) {
      if (!one.isClosed || _choices.accounts.containsKey(one.id)) continue;
      if (accounts[one.id] case final id?) {
        await repository.archive(id, _change);
      }
    }
  }

  Future<void> writeCategories() async {
    final repository = CategoryRepository(_db);
    for (final one in await repository.all()) {
      if (one.isArchived || one.system != null) continue;
      if (one.kind == .transfer) continue;
      _categories.putIfAbsent((
        formerKey(one.nameIn(_words.language)),
        one.kind == .income,
      ), () => one.id!);
    }
    final asked = [
      for (final one in _plan.payments)
        if (_nameOf(one.target) case final name?)
          (
            name: name,
            isIncome: !one.payment.amount.isNegative,
            isOfSomeone: one.target is ToSomeone,
          ),
      for (final one in _plan.repeats)
        if (_nameOf(one.target) case final name?)
          (
            name: name,
            isIncome: one.repeat.kind == .income,
            isOfSomeone: one.target is ToSomeone,
          ),
    ];
    for (final (:name, :isIncome, :isOfSomeone) in asked) {
      final key = (formerKey(name), isIncome);
      if (_categories.containsKey(key)) continue;
      _categories[key] = await repository.save(
        Category(
          name: name,
          kind: isIncome ? .income : .expense,
          nature: .discretionary,
          icon: isOfSomeone ? 'person' : 'other',
          colour: 'grey',
        ),
        _change,
        language: _words.language,
      );
      createdCategories++;
    }
    final holdsCorrection =
        _plan.corrections.isNotEmpty ||
        _plan.payments.any((one) => one.target is ToCorrection);
    if (holdsCorrection && await _db.unexplainedCategory() == null) {
      await _insertUnexplained();
    }
  }

  static String? _nameOf(MovingTarget target) => switch (target) {
    ToNewCategory(:final name) || ToSomeone(:final name) => name,
    ToCategory() || ToLoans() || ToCorrection() || ToNothing() => null,
  };

  /// A built-in one, which no list offers: it stands beside that of transfers.
  Future<void> _insertUnexplained() async {
    final beside = await _db.transferCategory();
    final transfer = await (_db.select(
      _db.categoryTable,
    )..where((row) => row.id.equals(beside))).getSingle();
    await _db
        .into(_db.categoryTable)
        .insert(
          CategoryRow(
            id: _change.newId(),
            householdId: transfer.householdId,
            createdAt: _change.at,
            updatedAt: _change.at,
            parentId: transfer.parentId,
            name: startingCategoryName(
              unexplainedCategory.key,
              _words.language,
            )!,
            nameKey: unexplainedCategory.key,
            kind: transfer.kind,
            nature: unexplainedCategory.nature,
            icon: 'other',
            colour: transfer.colour,
            sortOrder: transfer.sortOrder,
            systemKey: unexplainedCategory.system,
          ),
        );
  }

  Future<void> writeEvents() async {
    final repository = EventRepository(_db);
    final currencies = <int, Map<String, int>>{};
    for (final one in _plan.payments) {
      if (one.event case final event?) {
        final counts = currencies[event] ??= {};
        final code = one.payment.amount.currency.code;
        counts[code] = (counts[code] ?? 0) + 1;
      }
    }
    for (final (at, one) in _choices.events.indexed) {
      final counts = currencies[at]?.entries.toList() ?? const [];
      final currency = counts.isEmpty
          ? null
          : counts.reduce((a, b) => b.value > a.value ? b : a).key;
      final id = currency == null
          ? null
          : await repository.save((
              name: one.name,
              kind: one.kind,
              first: one.first,
              last: one.last,
              currency: Currency.of(currency),
              planned: null,
              isOutOfUsual: true,
              // Its expenses are known: nothing else is asked about.
              isProposed: false,
            ), _change);
      _events.add((id: id ?? '', name: one.name, isOutOfUsual: true));
    }
  }

  /// Every row, oldest first as the file gives them.
  Future<void> writeRows() async {
    final unexplained = await _db.unexplainedCategory();
    final rows = [
      for (final one in _plan.payments)
        (
          ref: one.payment.ref,
          into: null as String?,
          entry: _payment(one, unexplained) as Entry,
        ),
      for (final one in _plan.moves)
        (ref: one.out.id, into: one.into.id, entry: _transfer(one)),
      for (final MapEntry(:key, :value) in _plan.corrections.entries)
        (
          ref: balanceRef(key),
          into: null,
          entry: _correction(
            accounts[key]!,
            value,
            _change.today,
            unexplained!,
          ),
        ),
    ];
    final repository = EntryRepository(_db);
    for (var from = 0; from < rows.length; from += _chunk) {
      final some = rows.skip(from).take(_chunk).toList();
      final ids = await repository.save([
        for (final one in some) one.entry,
      ], _change);
      await _db.batch((batch) {
        for (final (at, one) in some.indexed) {
          written[one.ref] = ids[at];
          batch.customStatement(_mark, [_batch, one.ref, ids[at]]);
          if (one.into case final into?) {
            batch.customStatement(_markPeer, [_batch, into, ids[at]]);
          }
        }
      });
      _onProgress?.call(from + some.length, rows.length);
    }
  }

  /// What the correction that the user asked for is, among the rows.
  static String balanceRef(String formerId) => 'balance:$formerId';

  /// The other app counted them as done.
  static const _mark =
      'UPDATE "transaction" SET import_batch_id = ?, external_ref = ?, '
      "status = 'cleared' WHERE id = ?";
  static const _markPeer =
      'UPDATE "transaction" SET import_batch_id = ?, external_ref = ?, '
      "status = 'cleared' WHERE transfer_peer_id = ?";

  Payment _correction(
    String account,
    Money amount,
    Day day,
    String category, {
    FormerRow? row,
    String? formerCategory,
    bool isToReview = false,
  }) => Payment(
    accountId: account,
    day: day,
    amount: amount,
    splits: [Split(amount: amount, categoryId: category, source: .rule)],
    status: .cleared,
    source: .migration,
    rawText: _text(row?.text),
    note: _text(row?.memo),
    isToReview: isToReview,
    isUnexplained: true,
    formerCategory: formerCategory,
  );

  Payment _payment(MovingPayment one, String? unexplained) {
    final FormerPayment(:row, :amount, :original) = one.payment;
    final account = accounts[row.accountId]!;
    if (one.target is ToCorrection) {
      return _correction(
        account,
        amount,
        one.payment.day,
        unexplained!,
        row: row,
        formerCategory: one.formerCategory,
        isToReview: one.isToReview,
      );
    }
    final foreign = original == null
        ? null
        : ForeignAmount(
            original: original,
            status: .realised,
            source: .user,
            rate: realisedRate(from: original, to: amount),
          );
    final isLoan = one.target is ToLoans;
    final had = switch (_matched[one.payment.ref]) {
      final Payment had => had,
      _ => null,
    };
    if (isLoan) {
      return Payment(
        accountId: account,
        day: one.payment.day,
        amount: amount,
        splits: [Split(amount: amount, person: one.person ?? _words.somebody)],
        status: .cleared,
        source: .migration,
        rawText: _text(row.text),
        note: _text(row.memo) ?? had?.note,
        isToReview: one.isToReview || (had?.isToReview ?? false),
        foreign: foreign,
        isLoan: true,
        formerCategory: one.formerCategory,
      );
    }
    return Payment(
      accountId: account,
      day: one.payment.day,
      amount: amount,
      splits: _splits(one, had),
      payee: had?.payee,
      status: .cleared,
      source: .migration,
      rawText: _text(row.text) ?? had?.rawText,
      note: _text(row.memo) ?? had?.note,
      tags: had?.tags ?? const {},
      isToReview: one.isToReview || (had?.isToReview ?? false),
      foreign: foreign,
      country: had?.country,
      isExpectedBack: had?.isExpectedBack ?? false,
      isOccasional: had?.isOccasional ?? false,
      event: switch (one.event) {
        final at? => _events[at],
        null => had?.event,
      },
      isByCard: had?.isByCard,
      expiresOn: had?.expiresOn,
      formerCategory: one.formerCategory,
    );
  }

  /// The one category the file gives, or the parts the user had made of it in
  /// this app: its receipt divided it.
  List<Split> _splits(MovingPayment one, Payment? had) {
    final FormerPayment(:amount, :original) = one.payment;
    final parts = had == null || had.isLoan ? const <Split>[] : had.splits;
    final person = one.person;
    if (parts.length > 1 && original == null && had!.foreign == null) {
      return [
        for (final part in parts)
          Split(
            amount: part.amount,
            categoryId: part.categoryId,
            person: part.person ?? person,
            memo: part.memo,
            source: part.source,
            isConfirmed: part.isConfirmed,
          ),
      ];
    }
    final category = switch (one.target) {
      ToCategory(:final id) => id,
      ToNewCategory(:final name) || ToSomeone(:final name) =>
        _categories[(formerKey(name), !amount.isNegative)],
      ToNothing() => parts.singleOrNull?.categoryId,
      ToLoans() || ToCorrection() => null,
    };
    return [
      Split(
        amount: amount,
        categoryId: category,
        person: person ?? parts.singleOrNull?.person,
        source: switch (one.target) {
          _ when category == null => .none,
          ToNothing() => parts.single.source,
          _ => .imported,
        },
      ),
    ];
  }

  Transfer _transfer(FormerMove one) {
    final had = _matched[one.out.id];
    final (out, into) = (one.out, one.into);
    final texts = {
      for (final row in [out, into]) ...[?_text(row.text), ?_text(row.memo)],
    };
    return Transfer(
      fromId: accounts[out.accountId]!,
      toId: accounts[into.accountId]!,
      day: one.day,
      sent: one.sent,
      received: one.received,
      source: .migration,
      // Both sides say the same most of the time.
      note: texts.isEmpty ? had?.note : texts.join('\n'),
      tags: had?.tags ?? const {},
      isToReview: had?.isToReview ?? false,
      expiresOn: had?.expiresOn,
    );
  }

  static String? _text(String? text) {
    final clean = text?.trim() ?? '';
    return clean.isEmpty ? null : clean;
  }

  /// What is between the user and each person starts settled, but for those
  /// with whom it is not over.
  Future<void> settleLoans() async {
    final repository = LoanRepository(_db);
    for (final one in await repository.all(_change.today)) {
      if (!one.trail.canSettle) continue;
      if (_choices.stillOwed.contains(formerKey(one.name))) continue;
      await repository.settle(one.personId, one.currency, _change);
    }
  }

  Future<void> writeRepeats() async {
    final repository = SeriesRepository(_db);
    final names = {for (final one in _former.categories) one.id: one.name};
    for (final one in _plan.repeats) {
      final FormerRepeat(:kind, :text) = one.repeat;
      final name =
          _text(text) ?? _text(names[one.repeat.categoryId]) ?? _words.somebody;
      final isIncome = kind == .income;
      final to = kind == .movedOut ? accounts[one.repeat.toAccountId] : null;
      await repository.create(
        (
          kind: isIncome
              ? .income
              : to == null
              ? .bill
              : .transfer,
          name: name,
          categoryId: to != null
              ? null
              : switch (one.target) {
                  ToCategory(:final id) => id,
                  ToNewCategory(:final name) || ToSomeone(:final name) =>
                    _categories[(formerKey(name), isIncome)],
                  ToLoans() || ToCorrection() || ToNothing() => null,
                },
          isAutopay: false,
          noticeDays: null,
          commitmentEndsOn: null,
          plannedEndOn: null,
          isReminderOn: true,
          leadDays: _leadDays,
          isCountedOn: true,
          isEstimateCounted: true,
          isUseAsked: true,
        ),
        (
          first: one.first,
          recurrence: one.recurrence,
          price: one.amount,
          accountId: accounts[one.repeat.accountId]!,
          toAccountId: to,
          payee: to == null ? name : null,
          isAmountVariable: false,
          careful: null,
          isChargeUnknown: false,
          trial: null,
        ),
        _change,
      );
    }
  }

  /// As a form of this app starts.
  static const _leadDays = 3;
}
