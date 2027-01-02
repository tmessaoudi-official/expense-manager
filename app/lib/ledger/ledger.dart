import 'dart:async';

import 'package:engines/engines.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';
import 'package:uuid/uuid.dart';

/// The only reading of the clock for what the user sees and saves.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

Day dayOf(DateTime moment) => Day(moment.year, moment.month, moment.day);

/// The day it is on the phone. It changes at midnight, and is looked up again
/// when the app comes back to the front.
final todayProvider = Provider<Day>((ref) {
  final now = ref.watch(clockProvider)();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return dayOf(now);
});

const _identifiers = Uuid();

/// What each write is given: the moment, the user's day, new identifiers.
final changeProvider = Provider<Change Function()>((ref) {
  return () {
    final now = ref.read(clockProvider)();
    return Change(at: now.toUtc(), today: dayOf(now), newId: _identifiers.v7);
  };
});

/// Every account with its balance today, the archived ones last.
final accountsProvider = StreamProvider<List<AccountBalance>>(
  (ref) =>
      ref.watch(storeProvider).accounts.watchBalances(ref.watch(todayProvider)),
  retry: _never,
);

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(storeProvider).categories.watch(),
  retry: _never,
);

final payeesProvider = StreamProvider<List<Payee>>(
  (ref) => ref.watch(storeProvider).payees.watch(),
  retry: _never,
);

final tagNamesProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(storeProvider).tags.watchNames(),
  retry: _never,
);

/// Whom expenses were paid for (`LED-016`), by name.
final peopleProvider = StreamProvider<List<PaidFor>>(
  (ref) => ref.watch(storeProvider).people.watch(),
  retry: _never,
);

/// Null until the first account is made.
final ownerProvider = StreamProvider<Person?>(
  (ref) => ref.watch(storeProvider).identity.watchOwner(),
  retry: _never,
);

/// The categories an entry can be given: neither archived nor in a group that
/// is.
List<Category> categoriesToPick(List<Category> all) {
  final hidden = {
    for (final category in all)
      if (category.isArchived) category.id,
  };
  return [
    for (final category in all)
      if (!hidden.contains(category.id) && !hidden.contains(category.parentId))
        category,
  ];
}

typedef Suggest = Future<Categorised> Function(
  RuleSubject entry, {
  required CategoryKind kind,
  required Day today,
});

/// The category of an entry that is being typed (`CAP-001`).
final suggestProvider = Provider<Suggest>(
  (ref) => ref.watch(storeProvider).guesses.suggest,
);

/// The category of the last purchase at a payee (`RUL-004`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final lastBoughtProvider = FutureProvider.autoDispose.family<String?, String>(
  (ref, payeeId) => ref.watch(storeProvider).guesses.lastBought(payeeId),
  retry: _never,
);

/// The categories the app found, that wait for the user (`SCR-008`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final guessesProvider = StreamProvider.autoDispose<List<Guess>>(
  (ref) => ref.watch(storeProvider).guesses.watch(),
  retry: _never,
);

/// How many of them there are.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final waitingProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(storeProvider).guesses.count(),
  retry: _never,
);

/// Two entries that may be one transfer, that wait for the user (`ENG-006`
/// rule 8).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final pairsProvider = StreamProvider.autoDispose<List<ProposedTransfer>>(
  (ref) => ref.watch(storeProvider).transfers.watchProposed(),
  retry: _never,
);

/// How many of them there are.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final pairsCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(storeProvider).transfers.count(),
  retry: _never,
);

/// Whether a transfer was made of two entries (`LED-005` acceptance 4).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final isJoinedProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, id) => ref.watch(storeProvider).transfers.watchIsJoined(id),
  retry: _never,
);

/// Of the last proposals the user answered, how many they kept (`RUL-004`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final keptProvider = StreamProvider.autoDispose<({int kept, int all})>(
  (ref) => ref.watch(storeProvider).guesses.watchKept(),
  retry: _never,
);

typedef EntryList = ({int limit, String? accountId});

// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final entriesProvider = StreamProvider.autoDispose
    .family<List<Entry>, EntryList>(
      (ref, list) => ref
          .watch(storeProvider)
          .entries
          .watchLatest(limit: list.limit, accountId: list.accountId),
      retry: _never,
    );

typedef EntrySearch = ({int limit, EntryFilter filter});

/// What a search finds (`LED-009`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final foundProvider = StreamProvider.autoDispose.family<Found, EntrySearch>(
  (ref, search) => ref
      .watch(storeProvider)
      .entries
      .watchFound(search.filter, limit: search.limit),
  retry: _never,
);

/// Whether a statement holds the entry (`LED-010`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final isReconciledProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, id) => ref.watch(storeProvider).entries.isReconciled(id),
  retry: _never,
);

/// The purchase that an income repays (`LED-011`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final repaidProvider = StreamProvider.autoDispose.family<Owed?, String>(
  (ref, id) => ref.watch(storeProvider).repayments.watchRepaid(id),
  retry: _never,
);

/// A purchase, while it is still expected back.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final awaitedProvider = StreamProvider.autoDispose.family<Owed?, String>(
  (ref, id) => ref.watch(storeProvider).repayments.watchAwaited(id),
  retry: _never,
);

typedef WorthOf = ({Money money, Day day, Currency into});

/// What money of a day is in the currency of the purchase it repays.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final worthProvider = StreamProvider.autoDispose.family<Returned, WorthOf>(
  (ref, of) =>
      ref.watch(storeProvider).repayments.watchWorth(of.money, of.day, of.into),
  retry: _never,
);

/// What repaid a purchase, and what came in since and could.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final cameInProvider = StreamProvider.autoDispose.family<List<CameIn>, String>(
  (ref, id) => ref.watch(storeProvider).repayments.watchCameIn(id),
  retry: _never,
);

typedef Incoming = ({Money money, Day day});

/// The purchases of which an income is just what is missing.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final repaidByProvider = StreamProvider.autoDispose
    .family<List<Owed>, Incoming>(
      (ref, incoming) => ref
          .watch(storeProvider)
          .repayments
          .watchMatching(incoming.money, incoming.day),
      retry: _never,
    );

typedef LimitedDay = ({String accountId, Day day, String? but});

/// What limits an account on a day, without one of its purchases (`LED-014`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final limitsOnProvider = StreamProvider.autoDispose
    .family<LimitsOnDay?, LimitedDay>(
      (ref, of) => ref
          .watch(storeProvider)
          .accounts
          .watchLimitsOn(of.accountId, of.day, but: of.but),
      retry: _never,
    );

/// What each account with limits still pays today, by its identifier.
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final limitedProvider = StreamProvider.autoDispose<Map<String, LimitedToday>>(
  (ref) => ref
      .watch(storeProvider)
      .accounts
      .watchLimited(ref.watch(todayProvider))
      .map((all) => {for (final one in all) one.account.id!: one}),
  retry: _never,
);

/// How many entries the user wants to come back to (`LED-017`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final toReviewCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(storeProvider).entries.watchToReview(),
  retry: _never,
);

/// The accounts whose card must be used this month, by their identifier, and
/// what was done so far (`LED-018`).
// The type of an automatically disposed provider is not exported.
// ignore: specify_nonobvious_property_types
final usedCardsProvider = StreamProvider.autoDispose<Map<String, UsedCard>>(
  (ref) => ref
      .watch(storeProvider)
      .cards
      .watchUsed(ref.watch(todayProvider))
      .map((all) => {for (final one in all) one.account.id!: one}),
  retry: _never,
);

typedef PaidBefore = ({
  String accountId,
  Day on,
  String? payee,
  String? seriesId,
  String? but,
});

/// What the user last said of a payment like this one: whether the card paid
/// it. Null when they said nothing.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final lastAnswerProvider = FutureProvider.autoDispose.family<bool?, PaidBefore>(
  (ref, of) => ref
      .watch(storeProvider)
      .cards
      .lastAnswer(
        of.accountId,
        on: of.on,
        today: ref.watch(todayProvider),
        payee: of.payee,
        seriesId: of.seriesId,
        but: of.but,
      ),
  retry: _never,
);

/// The categories are in the order of their identifiers, with a space between
/// two: a set is never equal to another one.
typedef ToPay = ({
  String accountId,
  Day day,
  String? payee,
  String categoryIds,
  String? but,
});

/// The accounts that can pay a purchase, and how each stands (`LED-019`).
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final canPayProvider = StreamProvider.autoDispose.family<List<CanPay>, ToPay>(
  (ref, of) => ref
      .watch(storeProvider)
      .cards
      .watchPaying(
        accountId: of.accountId,
        day: of.day,
        today: ref.watch(todayProvider),
        payee: of.payee,
        categoryIds: {
          for (final id in of.categoryIds.split(' '))
            if (id.isNotEmpty) id,
        },
        but: of.but,
      ),
  retry: _never,
);

typedef Statement = ({String accountId, Day day});

/// What no statement confirmed yet on an account until a day.
// The type of a family is not exported.
// ignore: specify_nonobvious_property_types
final openLinesProvider = StreamProvider.autoDispose
    .family<({List<Open> lines, List<Open> later}), Statement>(
      (ref, statement) => ref
          .watch(storeProvider)
          .entries
          .watchOpen(statement.accountId, until: statement.day),
      retry: _never,
    );

/// What the first categories offered are chosen from.
const EntryList recentEntries = (limit: 200, accountId: null);

/// An error of the ledger is not a hiccup of the network: it is shown.
Duration? _never(int _, Object _) => null;

/// What the balances of the pockets are made from (`ENG-001`), each one as
/// [balanceOf] gives it.
Iterable<AccountState> statesOf(
  Iterable<AccountBalance> accounts, {
  Money Function(AccountBalance held)? balanceOf,
}) => accounts.map(
  (held) => AccountState(
    balance: balanceOf?.call(held) ?? held.balance,
    type: held.account.type,
    convertibility: held.account.convertibility,
    isOnBudget: held.account.isOnBudget,
    isArchived: held.account.isArchived,
    isApart: held.account.limits != null,
  ),
);

/// Those whose money is in the total of its currency (`ENG-001` rule 2).
Iterable<AccountBalance> inTotal(Iterable<AccountBalance> accounts) => accounts
    .where((held) => held.account.isOnBudget || held.account.limits == null);

/// Saves an account. The first one also makes the household, with the currency
/// of this account as the home currency, until the first run asks (`SET-001`).
Future<String> saveAccount(
  WidgetRef ref,
  Account account, {
  required String locale,
}) async {
  final store = ref.read(storeProvider);
  final change = ref.read(changeProvider);
  if (await store.identity.watchOwner().first == null) {
    await store.identity.createOwner(
      Person(
        id: _identifiers.v7(),
        householdId: _identifiers.v7(),
        name: '',
        locale: locale,
        homeCurrency: account.currency,
        reportingCurrency: account.currency,
        digits: DigitsStyle.latin,
        weekStart: DateTime.monday,
        country: account.country,
      ),
      change(),
    );
  }
  return await store.accounts.save(account, change());
}
