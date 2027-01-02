import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/shares.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

/// Who pays a purchase of an account that has limits (`LED-014`).
void main() {
  final eur = Currency.of('EUR');
  final day = Day(2026, 12, 22);
  Account account(
    String id, {
    AccountLimits? limits,
    bool isArchived = false,
  }) => Account(
    id: id,
    name: id,
    type: AccountType.card,
    country: 'FR',
    opening: Money.zero(eur),
    openingDay: Day(2026, 12, 1),
    limits: limits,
    isArchived: isArchived,
  );
  const limits = AccountLimits(
    beyond: BeyondLimit.rest,
    dayMostMinor: 2500,
    restAccountId: 'bank',
  );
  final accounts = {
    for (final one in [account('card', limits: limits), account('bank')])
      one.id: one,
  };
  Payment paid({
    int amount = -3200,
    EntrySource source = EntrySource.manual,
    EntryStatus status = EntryStatus.pending,
    Cover? cover,
  }) => Payment(
    id: 'purchase',
    accountId: 'card',
    day: day,
    amount: Money(amount, eur),
    splits: [Split(amount: Money(amount, eur))],
    source: source,
    status: status,
    cover: cover,
  );
  TypedAmount typed(int minor) => TypedAmount.of(Money(minor, eur));
  bool limited(EntryForm form, {bool isOfSeries = false}) =>
      isLimited(form, accounts['card']!, isOfSeries: isOfSeries);

  test('only a purchase that is new, or that moved, is looked at', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(3200),
      accountId: 'card',
    );
    expect(limited(form), isTrue);
    expect(limited(form, isOfSeries: true), isFalse);
    expect(limited(form.copyWith(kind: EntryKind.income)), isFalse);
    expect(isLimited(form, accounts['bank']!, isOfSeries: false), isFalse);
    final before = EntryForm.of(paid());
    expect(limited(before), isFalse);
    expect(limited(before.copyWith(note: 'Avec Leïla')), isFalse);
    // The same keys again are the same amount.
    expect(limited(before.copyWith(amount: typed(3200))), isFalse);
    expect(limited(before.copyWith(amount: typed(3300))), isTrue);
    expect(limited(before.copyWith(day: () => day.addDays(1))), isTrue);
    expect(
      limited(
        EntryForm.of(paid(amount: 3200)).copyWith(kind: EntryKind.expense),
      ),
      isTrue,
    );
    for (final kept in [
      paid(source: EntrySource.import),
      paid(status: EntryStatus.cleared),
      paid(status: EntryStatus.reconciled),
    ]) {
      expect(
        limited(EntryForm.of(kept).copyWith(amount: typed(9900))),
        isFalse,
      );
    }
  });

  test('in another currency, what a place holds is a limit too', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(10000),
      other: typed(9000),
      currency: Currency.of('USD'),
      accountId: 'card',
    );
    Shares? of(AccountLimits limits, {int? balance = 4000}) => sharesOf(
      form,
      accounts: accounts,
      limits: LimitsOnDay(
        account: accounts['card']!,
        limits: limits,
        spent: Money.zero(eur),
        balance: balance == null ? null : Money(balance, eur),
      ),
      day: day,
    );
    const shop = AccountLimits(beyond: BeyondLimit.stop, onlyAt: 'Amazon');
    final stopped = of(shop)!;
    expect(
      (stopped.isStopped, stopped.own.minor, stopped.rest.minor),
      (true, 4000, 5000),
    );
    expect(stopped.reason, LimitReason.balance);
    expect(of(shop, balance: 9000), isNull);
    expect(of(shop, balance: null), isNull);
    // An account that lends, and whose rest nobody pays, has no such limit.
    const stops = AccountLimits(beyond: BeyondLimit.stop, dayMostMinor: 9900);
    expect(of(stops), isNull);
  });

  group('above what the account holds', () {
    int? held(
      int minor, {
      BeyondLimit beyond = .stop,
      int? balance = 1000,
      int? dayMost,
      String? onlyAt,
      int? dollars,
    }) => aboveHeld(
      EntryForm(
        kind: EntryKind.expense,
        amount: typed(dollars ?? minor),
        other: typed(dollars == null ? 0 : minor),
        currency: dollars == null ? null : Currency.of('USD'),
        accountId: 'card',
      ),
      accounts: accounts,
      limits: LimitsOnDay(
        account: accounts['card']!,
        limits: AccountLimits(
          beyond: beyond,
          restAccountId: beyond == .rest ? 'bank' : null,
          dayMostMinor: dayMost,
          onlyAt: onlyAt,
        ),
        spent: Money.zero(eur),
        balance: balance == null ? null : Money(balance, eur),
      ),
      day: day,
    )?.minor;

    test('is said where the user is stopped, with what is held', () {
      expect(held(1001), 1000);
      expect(held(1000), isNull);
      expect(held(1200, balance: 0), 0);
      // Nothing is left on an account that is below zero.
      expect(held(1200, balance: -500), 0);
      expect(held(1200, balance: null), isNull);
      expect(held(1200, dollars: 1300), 1000);
      expect(held(900, dollars: 1300), isNull);
    });

    test('is not said beside a limit that says it already', () {
      expect(held(1200, dayMost: 1100), isNull);
      expect(held(1200, onlyAt: 'Amazon'), isNull);
      expect(held(1200, beyond: .rest), isNull);
    });
  });

  test('without limits to ask, what was shared stays so', () {
    Shares? of(EntryForm form) =>
        sharesOf(form, accounts: accounts, limits: null, day: day);
    final form = EntryForm.of(
      paid(cover: (accountId: 'bank', amount: Money(700, eur))),
    );
    expect(of(form)?.cover, (accountId: 'bank', amount: Money(700, eur)));
    expect(of(form.copyWith(amount: typed(4000)))?.own.minor, 3300);
    // Less than what the other one paid: nothing is left to share.
    expect(of(form.copyWith(amount: typed(700))), isNull);
    expect(of(form.withAccount(accounts['bank']!)), isNull);
    expect(of(EntryForm.of(paid())), isNull);
  });

  test('what was shared by hand does not outlive what allowed it', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(3200),
      accountId: 'card',
    ).copyWith(cover: () => (accountId: 'bank', amount: typed(0)));
    Shares? of(AccountLimits limits, {Account? bank}) => sharesOf(
      form,
      accounts: {...accounts, 'bank': ?bank},
      limits: LimitsOnDay(
        account: accounts['card']!,
        limits: limits,
        spent: Money.zero(eur),
        balance: null,
      ),
      day: day,
    );
    expect(of(limits)?.own.minor, 3200);
    // The account stops now: it asks again.
    const stops = AccountLimits(beyond: BeyondLimit.stop, dayMostMinor: 2500);
    expect(of(stops)?.isStopped, isTrue);
    // The other one was put away.
    final away = account('bank', isArchived: true);
    expect(of(stops, bank: away)?.isStopped, isTrue);
    expect(
      sharesOf(
        form,
        accounts: {...accounts, 'bank': away},
        limits: null,
        day: day,
      ),
      isNull,
    );
  });

  test('what was shared by hand goes with the limits, unless it is saved', () {
    final plain = {...accounts, 'card': account('card')};
    Shares? of(EntryForm form) =>
        sharesOf(form, accounts: plain, limits: null, day: day);
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(3200),
      accountId: 'card',
    ).copyWith(cover: () => (accountId: 'bank', amount: typed(1200)));
    expect(of(form), isNull);
    final saved = EntryForm.of(
      paid(cover: (accountId: 'bank', amount: Money(700, eur))),
    ).copyWith(cover: () => (accountId: 'bank', amount: typed(1200)));
    expect(of(saved)?.rest.minor, 1200);
    // The rest may come from another one than before.
    final other = sharesOf(
      saved.copyWith(cover: () => (accountId: 'cash', amount: typed(700))),
      accounts: {...plain, 'cash': account('cash')},
      limits: null,
      day: day,
    );
    expect(other?.cover, (accountId: 'cash', amount: Money(700, eur)));
  });

  test('what was shared by hand is kept in a draft, not on another day', () {
    final form = EntryForm(
      kind: EntryKind.expense,
      amount: typed(3200),
      accountId: 'card',
    ).copyWith(cover: () => (accountId: 'bank', amount: typed(1200)));
    final back = EntryForm.read(form.toDraft(today: day), today: day)!;
    Shares? of(EntryForm form) =>
        sharesOf(form, accounts: accounts, limits: null, day: day);
    expect(of(back)?.cover, (accountId: 'bank', amount: Money(1200, eur)));
    expect(back.copyWith(note: 'Avec Leïla').cover, isNotNull);
    expect(back.copyWith(day: () => day.addDays(-1)).cover, isNull);
    expect(back.copyWith(amount: typed(3300)).cover, isNull);
    expect(back.duplicate().cover, isNull);
    // More than all of it is all of it.
    final all = of(
      back.copyWith(cover: () => (accountId: 'bank', amount: typed(9900))),
    )!;
    expect((all.payer.id, all.rest.minor, all.cover), ('bank', 3200, null));
  });
}
