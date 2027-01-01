import 'package:engines/engines.dart' hide Series;
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/receipts/receipt_form.dart';
import 'package:expense_manager/receipts/receipt_review.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store/store.dart';

import '../phone.dart';

final Currency _eur = Currency.of('EUR');
final Currency _tnd = Currency.of('TND');

Money _euros(int minor) => Money(minor, _eur);

Account _account(
  String id, {
  AccountType type = AccountType.current,
  Currency? currency,
}) => Account(
  id: id,
  name: id,
  type: type,
  country: 'FR',
  opening: Money.zero(currency ?? _eur),
  openingDay: Day(2026, 12, 1),
);

final Account _bank = _account('bank');
final Account _meal = _account('meal', type: AccountType.card);
final Account _purse = _account('purse', type: AccountType.cash);
final Account _loan = _account('loan', type: AccountType.loan);
final Account _tunis = _account('tunis', currency: _tnd);

ReceiptDraft _read(List<String> lines, {Currency? currency}) => readReceipt(
  lines,
  country: 'FR',
  accountCurrency: currency ?? _eur,
  payees: PayeeFinder(const []),
  today: testDay,
);

const _lines = [
  'CHEZ LEA', '21/12/2026', 'PAIN 5,00', 'VIN 15,00', 'REMISE -2,00', //
  'TOTAL 18,00', 'TITRES RESTAURANT 8,00', 'CB 10,00',
];

EntryForm _form(ReceiptDraft? draft, {Account? account}) =>
    formOfReceipt(draft, account: account ?? _bank, payees: const []);

ReceiptAtHand _hand(
  ReceiptDraft draft, {
  Map<int, String> accounts = const {},
}) => ReceiptAtHand(
  id: 'draft',
  form: _form(draft),
  draft: draft,
  accounts: accounts,
);

Map<String, Account> _all([List<Account>? some]) => {
  for (final one in some ?? [_bank, _meal, _purse, _loan]) one.id!: one,
};

/// What was read of a receipt, as the form of its expense (`CAP-007`,
/// `CAP-011`).
void main() {
  group('the name of a shop', () {
    for (final (printed, written) in [
      ('BOULANGERIE DU PORT', 'Boulangerie du Port'),
      ('LE MARCHE DE LEA', 'Le Marche de Lea'),
      ("L'EPI D'OR", "L'Epi d'Or"),
      ('Chez Léa', 'Chez Léa'),
      ('ÉPICERIE 24', 'Épicerie 24'),
      ('123', '123'),
    ]) {
      test('$printed is written $written', () {
        expect(asShopName(printed), written);
      });
    }
  });

  group('the account', () {
    Account? of(
      List<String> lines, {
      Map<String, String> known = const {},
      String? last = 'bank',
      List<Account>? among,
      Currency? currency,
    }) => accountFor(
      _read(lines, currency: currency),
      accounts: among ?? [_bank, _meal, _purse],
      known: known,
      last: last,
    );

    test('is the last one when the receipt says nothing', () {
      expect(of(['TOTAL 5,00', 'CB 5,00']), _bank);
      expect(
        accountFor(
          null,
          accounts: [_bank, _meal],
          known: const {},
          last: 'meal',
        ),
        _meal,
      );
    });

    test('is the one that has the printed name', () {
      expect(of(['TOTAL 5,00', 'CB 5,00'], known: {'CB': 'meal'}), _meal);
    });

    test('is the only purse for cash, and none of two', () {
      expect(of(['TOTAL 5,00', 'ESPECES 5,00']), _purse);
      final other = _account('other', type: AccountType.cash);
      expect(
        of(['TOTAL 5,00', 'ESPECES 5,00'], among: [_bank, _purse, other]),
        _bank,
      );
    });

    test('has the currency of the receipt when there is one', () {
      final lines = ['TOTAL 5,500 DT'];
      expect(of(lines, among: [_bank, _tunis]), _tunis);
      expect(of(lines), _bank);
      expect(of(['TOTAL 5,500 DT', 'CB 5,500'], known: {'CB': 'meal'}), _bank);
    });
  });

  group('the form', () {
    test('holds what was read', () {
      final form = _form(_read(_lines));
      expect(form.amount.money(_eur), _euros(1800));
      expect(form.payee, 'Chez Lea');
      expect(form.day, Day(2026, 12, 21));
      expect(form.accountId, 'bank');
      expect(form.currency, isNull);
      expect(form.kind, EntryKind.expense);
    });

    test('is empty of what was not', () {
      final form = _form(_read(['MERCI DE VOTRE VISITE']));
      expect(form.amount.isEmpty, isTrue);
      expect(form.day, isNull);
      expect(_form(null).isEmpty, isTrue);
    });

    test('keeps the currency of the receipt on another account', () {
      final form = _form(_read(['TOTAL 5,500 DT']));
      expect(form.currency, _tnd);
      expect(form.amount.money(_tnd), Money(5500, _tnd));
    });
  });

  group('two ways to pay', () {
    final draft = _read(_lines);
    const known = {0: 'meal', 1: 'bank'};
    final form = _form(draft);

    test('are offered until their accounts are known', () {
      final ways = ReceiptReview.of(_hand(draft)).waysOf(form, _all())!;
      expect(ways.$1.way.amount, _euros(800));
      expect(ways.$2.way.amount, _euros(1000));
      expect([ways.$1.account, ways.$2.account], [null, null]);
      expect(ReceiptReview.sharesOf(ways), isNull);
    });

    test('share the purchase, that is written once', () {
      final review = ReceiptReview.of(_hand(draft, accounts: known));
      final ways = review.waysOf(form, _all());
      final shares = ReceiptReview.sharesOf(ways)!;
      final entry =
          review
                  .written(form, _eur, shares)!
                  .toEntry(_all(), now: testNow, today: testDay, shares: shares)
              as Payment;
      expect(entry.accountId, 'meal');
      expect(entry.amount, _euros(-1800));
      expect(entry.cover, (accountId: 'bank', amount: _euros(1000)));
      expect(review.namesFor(entry, ways), {
        for (final (order, way) in draft.paidWith.indexed)
          way.label: known[order],
      });
    });

    test('keep what was said of the card of the one that asks', () {
      final review = ReceiptReview.of(_hand(draft, accounts: known));
      final said = form.copyWith(isByCard: () => true, cardOf: 'bank');
      final shares = ReceiptReview.sharesOf(review.waysOf(said, _all()))!;
      final entry =
          review
                  .written(said, _eur, shares)!
                  .toEntry(_all(), now: testNow, today: testDay, shares: shares)
              as Payment;
      expect((entry.accountId, entry.isByCard), ('meal', true));
    });

    test('leave no fee of an account that does not pay', () {
      final review = ReceiptReview.of(_hand(draft, accounts: known));
      final typed = form.copyWith(
        accountId: 'tunis',
        currency: () => _eur,
        fee: TypedAmount.of(Money(1500, _tnd)),
      );
      final all = _all([_bank, _meal, _tunis]);
      final shares = ReceiptReview.sharesOf(review.waysOf(typed, all))!;
      final entry = review
          .written(typed, _eur, shares)!
          .toEntry(all, now: testNow, today: testDay, shares: shares);
      expect(entry.fees, isEmpty);
    });

    test('are not offered for another amount, currency or kind', () {
      final review = ReceiptReview.of(_hand(draft, accounts: known));
      expect(
        review.waysOf(
          form.copyWith(amount: TypedAmount.of(_euros(1700))),
          _all(),
        ),
        isNull,
      );
      expect(
        review.waysOf(form.copyWith(kind: EntryKind.income), _all()),
        isNull,
      );
      expect(
        review.waysOf(form.copyWith(currency: () => _tnd), _all()),
        isNull,
      );
      expect(review.copyWith(isShared: false).waysOf(form, _all()), isNull);
    });

    test('are not offered when they are one, three or not all', () {
      for (final lines in [
        ['TOTAL 18,00', 'CB 18,00'],
        ['TOTAL 18,00', 'CB 8,00', 'CHEQUE 5,00', 'TITRES RESTAURANT 5,00'],
        ['TOTAL 19,00', 'CB 8,00', 'TITRES RESTAURANT 10,00'],
      ]) {
        final draft = _read(lines);
        expect(
          ReceiptReview.of(_hand(draft)).waysOf(_form(draft), _all()),
          isNull,
          reason: '$lines',
        );
      }
    });

    test('cannot both be of one account', () {
      final review = ReceiptReview.of(
        _hand(draft, accounts: const {0: 'bank', 1: 'bank'}),
      );
      expect(ReceiptReview.sharesOf(review.waysOf(form, _all())), isNull);
    });

    test('put what covers nothing first', () {
      final review = ReceiptReview.of(
        _hand(draft, accounts: const {0: 'bank', 1: 'loan'}),
      );
      final shares = ReceiptReview.sharesOf(review.waysOf(form, _all()))!;
      expect(shares.account.id, 'loan');
      expect(shares.rest, _euros(800));
    });

    test('of the same name and the same amount are two all the same', () {
      final draft = _read([
        ..._lines.take(6), 'CB 9,00', 'CB 9,00', //
      ]);
      final there = Payment(
        id: 'there',
        accountId: 'bank',
        day: Day(2026, 12, 21),
        amount: _euros(-900),
        splits: [Split(amount: _euros(-900))],
      );
      final hand = _hand(draft).paidBy(there, _euros(900));
      expect(hand.accounts, {0: 'bank'});
      final review = ReceiptReview.of(hand)
          .copyWith(accounts: {...hand.accounts, 1: 'meal'});
      final ways = review.waysOf(hand.form, _all())!;
      expect(ways.$1.account!.id, 'bank');
      expect(ways.$2.account!.id, 'meal');
      expect(review.areNamed(ways), isFalse);
    });

    group('of one amount', () {
      final draft = _read([
        ..._lines.take(6), 'CB 9,00', 'TITRES RESTAURANT 9,00', //
      ]);
      ReceiptAtHand paidBy(String account, Map<int, String> known) =>
          _hand(draft, accounts: known).paidBy(
            Payment(
              id: 'there',
              accountId: account,
              day: Day(2026, 12, 21),
              amount: _euros(-900),
              splits: [Split(amount: _euros(-900))],
            ),
            _euros(900),
          );
      Map<String, String> names(ReceiptAtHand hand) {
        final review = ReceiptReview.of(hand)
            .copyWith(accounts: {0: 'bank', 1: 'meal', ...hand.accounts});
        final ways = review.waysOf(hand.form, _all())!;
        return review.namesFor(hand.pays!, ways);
      }

      test('keep the account that each name is known for', () {
        final hand = paidBy('meal', const {0: 'bank', 1: 'meal'});
        expect(hand.accounts, {0: 'bank', 1: 'meal'});
        expect(names(hand), {'CB': 'bank', 'TITRES RESTAURANT': 'meal'});
      });

      test('are told apart by the one that is another account', () {
        expect(paidBy('meal', const {0: 'bank'}).accounts, {
          0: 'bank',
          1: 'meal',
        });
        expect(paidBy('bank', const {1: 'meal'}).accounts, {
          0: 'bank',
          1: 'meal',
        });
      });

      test('teach nothing when nobody can tell which is which', () {
        final hand = paidBy('bank', const {});
        expect(hand.accounts, {0: 'bank'});
        expect(names(hand), isEmpty);
      });
    });

    test('add what was missing to the payment that is there', () {
      final there = Payment(
        id: 'there',
        accountId: 'bank',
        day: Day(2026, 12, 22),
        amount: _euros(-1000),
        splits: [Split(amount: _euros(-1000), categoryId: 'food')],
        payee: 'CHEZ LEA PARIS',
        source: EntrySource.import,
      );
      final hand = _hand(
        draft,
        accounts: const {0: 'meal'},
      ).paidBy(there, _euros(1000));
      final review = ReceiptReview.of(hand);
      final ways = review.waysOf(hand.form, _all());
      final shares = ReceiptReview.sharesOf(ways)!;
      final entry =
          review
                  .written(hand.form, _eur, shares)!
                  .toEntry(_all(), now: testNow, today: testDay, shares: shares)
              as Payment;
      expect(entry.id, 'there');
      expect(entry.accountId, 'bank');
      expect(entry.amount, _euros(-1800));
      expect(entry.cover, (accountId: 'meal', amount: _euros(800)));
      expect(entry.day, Day(2026, 12, 22));
      expect(entry.source, EntrySource.import);
      expect(entry.splits.single.categoryId, 'food');
    });
  });

  group('the lines', () {
    final draft = _read(_lines);
    final form = _form(draft).copyWith(categoryId: () => 'food');
    ReceiptReview moving(Map<int, String> moved) =>
        ReceiptReview.of(_hand(draft)).copyWith(moved: moved);
    List<(String?, int)>? parts(Map<int, String> moved, [EntryForm? of]) {
      final written = moving(moved).written(of ?? form, _eur, null);
      if (written == null) return null;
      return [
        for (final part in written.parts)
          (part.categoryId, part.amount.money(_eur).minor),
      ];
    }

    test('are those of the receipt', () {
      expect(
        [for (final one in draft.items) one.label],
        [
          'PAIN', 'VIN', 'REMISE', //
        ],
      );
    });

    test('that stay divide nothing', () {
      expect(parts(const {}), isEmpty);
    });

    test('that are moved leave the rest where it was', () {
      expect(parts({1: 'wine'}), [('food', 300), ('wine', 1500)]);
      expect(parts({0: 'wine', 1: 'gifts'}), isNull);
      expect(parts({1: 'wine', 2: 'wine'}), [('food', 500), ('wine', 1300)]);
    });

    test('that are moved where the rest is divide nothing', () {
      expect(parts({1: 'food'}), isEmpty);
      expect(moving({1: 'food'}).written(form, _eur, null)!.categoryId, 'food');
    });

    test('that are the whole receipt take its category', () {
      final written = moving({0: 'wine', 1: 'wine', 2: 'wine'})
          .written(form, _eur, null)!;
      expect(written.parts, isEmpty);
      expect(written.categoryId, 'wine');
      expect(written.amount.money(_eur), _euros(1800));
    });

    test('are refused above the total, and a discount by itself', () {
      expect(
        parts({1: 'wine'}, form.copyWith(amount: TypedAmount.of(_euros(1400)))),
        isNull,
      );
      expect(parts({2: 'wine'}), isNull);
    });

    test('say nothing of another currency', () {
      final written = moving({1: 'wine'})
          .written(form.copyWith(currency: () => _tnd), _tnd, null)!;
      expect(written.parts, isEmpty);
    });

    test('leave alone what the user divided', () {
      final divided = form.withParts([
        FormPart(amount: TypedAmount.of(_euros(800)), categoryId: 'a'),
        FormPart(amount: TypedAmount.of(_euros(1000)), categoryId: 'b'),
      ]);
      expect(parts({1: 'wine'}, divided), [('a', 800), ('b', 1000)]);
    });
  });

  test('the only way to pay gives its name to the account', () {
    final draft = _read(['TOTAL 18,00', 'CB 18,00']);
    final hand = _hand(draft);
    Payment paid(String on, {Cover? cover}) => Payment(
      accountId: on,
      day: testDay,
      amount: _euros(-1800),
      splits: [Split(amount: _euros(-1800))],
      cover: cover,
    );
    final review = ReceiptReview.of(hand);
    expect(review.namesFor(paid('bank'), null), {'CB': 'bank'});
    expect(
      review.namesFor(
        paid('bank', cover: (accountId: 'meal', amount: _euros(500))),
        null,
      ),
      isEmpty,
    );
  });
}
