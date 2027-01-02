import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/amount_parser.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';

/// "PAIEMENT PAR CARTE", "CB", "ACHAT CB": how the card says it is one.
final _card = RegExp(
  '^(?:(?:PAIEMENT|ACHAT|FACTURE|PURCHASE)S? )?(?:PAR )?'
  r'(?:CB|CARTE(?: BANCAIRE)?|CARD)\b[*:]?',
);
final _date = RegExp(r'\b\d{1,2}([/.-])\d{1,2}(?:\1\d{2,4})?\b');

/// A number of a card, a terminal or a file, with the letters stuck to it.
final _number = RegExp(r'\b[A-Z*]*\d{4,}\w*');
final _spaces = RegExp(r'\s+');

/// What stays the same in the text of a bank when the same shop comes back
/// (`ENG-005` rule 1).
String cleanLabel(String raw) =>
    foldName(raw)
        .toUpperCase()
        .replaceFirst(_card, ' ')
        .replaceAll(_date, ' ')
        .replaceAll(_number, ' ')
        .replaceAll(_spaces, ' ')
        .trim();

final _notInWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);

/// Words of banks and of firms: two shops may share them.
const _common = {
  'achat', 'bancaire', 'card', 'carte', 'des', 'emis', 'eur', 'europe', //
  'facture', 'france', 'instantane', 'les', 'ltd', 'paiement', 'par', 'payment',
  'prelevement', 'prlv', 'purchase', 'recu', 'sarl', 'sas', 'sepa', 'the', //
  'tnd', 'tunisie', 'vir', 'virement',
};

/// The words of a text that can tell one shop from another.
Set<String> placeWords(String text) => {
  for (final word in foldName(cleanLabel(text)).split(_notInWord))
    if (word.length > 2 && word.contains(_letter) && !_common.contains(word))
      word,
};

/// Whether two texts name one shop, by their [placeWords]: every word of the
/// shorter one is in the other. One word in common would do for two shops of
/// one street.
bool isSamePlace(Set<String> one, Set<String> other) {
  final (few, many) = one.length < other.length ? (one, other) : (other, one);
  return few.isNotEmpty && many.containsAll(few);
}

final _withdrawal = RegExp(
  r'\b(?:dab|gab|atm|withdrawal|retrait (?:d.)?especes|cash advance)\b',
);

/// What a text begins with once the card, its number and the date are out of
/// it: "CB X1234 RETRAIT 12/12 PARIS".
final _taken = RegExp('^${_product}RETRAIT\\b');
final _charged = RegExp(
  '^$_product(?:COTIS(?:ATIONS?)?|FRAIS|COMMISSIONS?|FEES?)\\b',
);

/// The names of cards, that come before what was done with one.
const _product =
    '(?:(?:A|VISA|MASTERCARD|BLEUE|ELECTRON|CLASSIC|CLASSIQUE|STANDARD|PREMIER|'
    'GOLD|PLATINUM|INFINITE|WORLD|ELITE|BUSINESS|DEBIT|CREDIT|DIFFERE|'
    'IMMEDIAT|MUTUEL|INTERNATIONALE?) )*';

/// What the bank takes for the card, or for a withdrawal: nobody paid with it.
bool _isCharged(String label) => _charged.hasMatch(cleanLabel(label));

/// Money taken from a machine: it changed pocket and was not spent.
bool isWithdrawal(String label) =>
    !_isCharged(label) &&
    (_withdrawal.hasMatch(foldName(label)) ||
        _taken.hasMatch(cleanLabel(label)));

/// How the bank says that a payment was made.
enum BankWay { card, withdrawal, other }

/// A direct debit, a transfer or a cheque.
final _noCard = RegExp(
  '^(?:paiement (?:par )?)?'
  '(?:prlv|prelevement|vir|virement|cheque|chq|tip|direct debit|transfer|'
  r'standing order)\b',
);

/// How a payment was made, when its text tells. A withdrawal is one, whatever
/// else is in the text. What the bank takes for itself tells nothing.
BankWay? wayOf(String label) {
  if (_isCharged(label)) return null;
  if (isWithdrawal(label)) return .withdrawal;
  final text = foldName(label);
  if (_noCard.hasMatch(text)) return .other;
  return _card.hasMatch(text.toUpperCase()) ? .card : null;
}

final _amountAndCode = RegExp(r'(?<![\d.,])(\d[\d .,]*)\s?([A-Z]{3})\b');

/// What the merchant charged, when the text of the bank says it in another
/// currency than [account]: "TUNIS 100,000 TND". Above zero.
Money? originalIn(
  String label, {
  required Currency account,
  required String country,
}) {
  for (final match in _amountAndCode.allMatches(label.toUpperCase())) {
    final code = match[2]!;
    if (code == account.code || Currency.tryOf(code) == null) continue;
    final found = parseAmount(
      match[0]!,
      country: country,
      accountCurrency: account,
    );
    if (found == null || found.isAmbiguous || found.rest.isNotEmpty) continue;
    if (found.money.currency.code == code && !found.money.isZero) {
      return found.money;
    }
  }
  return null;
}
