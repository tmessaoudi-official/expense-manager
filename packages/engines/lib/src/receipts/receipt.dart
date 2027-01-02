import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:engines/src/imports/payee_finder.dart';
import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/money/amount_parser.dart';
import 'package:engines/src/money/currency.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/receipts/receipt_names.dart';
import 'package:engines/src/receipts/receipt_shop.dart';
import 'package:engines/src/receipts/receipt_words.dart';
import 'package:engines/src/time/day.dart';

/// A printed line that names something bought, or a discount: a help to share
/// the total between categories, never a complete list.
typedef ReceiptItem = ({
  /// Its name, without the signs that it cannot have (rule 16).
  String label,

  /// The same as it was read.
  String printed,
  Money amount,

  /// Times 1000, when it is printed: "0,350 kg" is 350.
  int? quantityMilli,

  /// What is counted, and the price of one. Both null when no printed price
  /// makes the amount with that quantity, and for one piece.
  ReceiptUnit? unit,
  Decimal? unitPrice,

  /// Of a discount, the place in the list of the article that it is of, when
  /// that is certain. Null when it may be of all that was bought.
  int? discountOf,
});

/// What a quantity counts.
enum ReceiptUnit { piece, kilogram, litre }

/// One way the receipt was paid: a meal card and a bank card are two of them.
/// Change that was given back is below zero.
typedef ReceiptPayment = ({String label, Money amount});

typedef ReceiptVat = ({int rateBp, Money amount});

/// How sure the total is.
enum TotalProof {
  /// The lines above it add up to it, or what was paid does, or its taxes and
  /// the price without them do, and nothing that was read says otherwise.
  proven(9500),

  /// It is the only one, and nothing adds up to it.
  alone(7000),

  /// No line is called a total, or two things that were read contradict each
  /// other. It is shown to be looked at.
  doubtful(6000),
  none(0);

  new(this.basisPoints);

  final int basisPoints;
}

/// What was read from one receipt (`ENG-025`). It is a draft: nothing is saved
/// before the user has seen it.
final class ReceiptDraft {
  const new _({
    required this.currency,
    required this.isCurrencyPrinted,
    required this.payeeId,
    required this.shop,
    required this.shopKeys,
    required this.day,
    required this.total,
    required this.isAmbiguous,
    required this.proof,
    required this.stampDuty,
    required this.vat,
    required this.payments,
    required this.items,
    required this.unread,
  });

  final Currency currency;

  /// The paper has the sign of [currency]. It is the one of the account when
  /// not.
  final bool isCurrencyPrinted;

  /// The payee of the user that the receipt names.
  final String? payeeId;

  /// The name of the shop, when what is printed tells it. Null rather than
  /// bits of words.
  final String? shop;

  /// What its other receipts print too, the surest first.
  final List<ShopKey> shopKeys;
  final Day? day;
  final Money? total;

  /// "12,500" in euros: twelve and a half, or twelve thousand.
  final bool isAmbiguous;
  final TotalProof proof;
  final Money? stampDuty;
  final List<ReceiptVat> vat;
  final List<ReceiptPayment> payments;
  final List<ReceiptItem> items;

  /// What each way to pay paid: money that was given back is taken off the
  /// cash that was given, or off the only way there is when it then makes the
  /// total. When nobody can say which way it came back, they are [payments] as
  /// they were printed.
  List<ReceiptPayment> get paidWith {
    final paid = <ReceiptPayment>[];
    var back = Money.zero(currency);
    var cash = -1;
    for (final one in payments) {
      if (one.amount.isNegative) {
        back += one.amount;
      } else if (cash >= 0 && isCash(one)) {
        paid[cash] = (
          label: paid[cash].label,
          amount: paid[cash].amount + one.amount,
        );
      } else if (!one.amount.isZero) {
        if (isCash(one)) cash = paid.length;
        paid.add(one);
      }
    }
    if (back.isZero) return paid;
    // Another way may be one that was not read: the total says whether it is.
    final isOnly = paid.length == 1 && paid.single.amount + back == total;
    final at = cash < 0 && isOnly ? 0 : cash;
    if (at < 0) return payments;
    final left = paid[at].amount + back;
    if (left.isNegative) return payments;
    // Cash that all came back paid nothing.
    if (left.isZero) return paid..removeAt(at);
    return paid..[at] = (label: paid[at].label, amount: left);
  }

  /// Lines of things bought whose amount could not be read.
  final int unread;

  /// The same one, of the payee that its shop is known by.
  ReceiptDraft ofPayee(String id) => _with(payeeId: id);

  /// The same one, its [items] as the user put them right.
  ReceiptDraft withItems(List<ReceiptItem> items) => _with(items: items);

  ReceiptDraft _with({String? payeeId, List<ReceiptItem>? items}) =>
      ReceiptDraft._(
        currency: currency,
        isCurrencyPrinted: isCurrencyPrinted,
        payeeId: payeeId ?? this.payeeId,
        shop: shop,
        shopKeys: shopKeys,
        day: day,
        total: total,
        isAmbiguous: isAmbiguous,
        proof: proof,
        stampDuty: stampDuty,
        vat: vat,
        payments: payments,
        items: items ?? this.items,
        unread: unread,
      );
}

/// Whether it was paid in cash: "ESPECES", of which a reader may have misread
/// one letter.
bool isCash(ReceiptPayment way) {
  const word = 'especes';
  final label = '${foldName(way.label)} ';
  bool isAt(int from) {
    var wrong = 0;
    for (var at = 0; at < word.length; at++) {
      if (label[from + at] != word[at]) wrong++;
    }
    return wrong <= 1;
  }

  return Iterable<int>.generate(max(0, label.length - word.length + 1))
      .any(isAt);
}

/// Reads the [lines] of a receipt, from top to bottom, as a reader of photos
/// gave them (`ENG-025`). It never sees the photo.
ReceiptDraft readReceipt(
  List<String> lines, {
  required String country,
  required Currency accountCurrency,
  required PayeeFinder payees,
  required Day today,
}) {
  final clean = [
    for (final line in lines)
      if (_clean(line) case final text when text.isNotEmpty) text,
  ];
  final printed = _printedIn(clean);
  return _Reading(
    clean,
    printed ?? accountCurrency,
    country,
    isCurrencyPrinted: printed != null,
  ).draft(payees: payees, today: today);
}

/// Without what the edge of the paper was read as. A bar that touches the one
/// figure of a day is kept: it may be another figure of it.
String _clean(String line) {
  final whole = _cut(line)
      .replaceAll(_longDash, '-')
      .replaceAll(_spaces, ' ')
      .trim();
  final text = whole.replaceFirst(_noise, '');
  final noise = whole.substring(0, whole.length - text.length);
  return noise.endsWith('|') && _Reading.beginsWithOneFigure(text)
      ? '|$text'
      : text;
}

/// No receipt is that wide: a longer line is noise, and would take its time.
String _cut(String line) =>
    line.length <= _widest ? line : line.substring(0, _widest);

const _widest = 200;

/// ">> EPICERIE" is the title of a shelf, and keeps its mark.
final _noise = RegExp(r'^(?!\W*>>)[^\p{L}\p{N}€.,-]+', unicode: true);
final _spaces = RegExp(r'\s+');

/// A minus that was drawn, or read, as another dash.
final _longDash = RegExp(
  '[\u2010-\u2015\u2212](?=\\d)|(?<=\\d)[\u2010-\u2015\u2212]',
);
final _letters = RegExp(r'\p{L}', unicode: true);

/// Rule 3. Two currencies on one receipt say nothing of the total: that of the
/// account is kept.
Currency? _printedIn(List<String> lines) {
  final printed = {
    for (final MapEntry(key: code, value: sign) in currencySigns.entries)
      if (lines.any(sign.hasMatch)) code,
  };
  return printed.length == 1 ? Currency.of(printed.single) : null;
}

/// An amount in a line, and where it stands.
typedef _Printed = ({int start, int end, Money amount});

enum _Kind { item, total, payment, stamp, other }

/// What the receipt says of its total.
typedef _Total = ({
  Money? total,
  TotalProof proof,

  /// The things bought stand above this line.
  int end,
  bool isAmbiguous,
  List<ReceiptPayment> payments,
});

/// A line that may be the total, and what speaks for it.
typedef _Candidate = ({
  int at,
  Money amount,
  bool isAmbiguous,

  /// The things bought add up to it.
  bool isBought,

  /// The payments that add up to it.
  List<ReceiptPayment>? paid,

  /// How many things prove it: what was bought, what was paid, the taxes.
  int proofs,

  /// Something that was read says another total.
  bool isDenied,
});

final class _Line {
  new(this.text, this.words, this.amounts);

  final String text;

  /// The same, in capitals and without accents.
  final String words;
  final List<_Printed> amounts;

  /// The one at its end, which is what the line is about.
  Money? amount;
  int? quantityMilli;

  /// The line of a pump that holds the price of one litre.
  String? ofOneLitre;

  /// It should have an amount, and none could be read.
  bool isUnread = false;
  _Kind kind = _Kind.other;

  /// The row of a tax that it is.
  _Tax? tax;

  /// "0,175kg X 6,99Eur/kg", and nothing else: what was weighed.
  _Weighed? weighed;

  /// The line above, when that is where the name stands.
  String? name;

  /// The same without the letter of a tax before its name: it says what the
  /// thing is called and how many there were, never what kind of line it is.
  _Line? plain;

  /// It is the name of the line under it, and nothing else.
  bool isName = false;

  /// What was left to pay once the discounts were taken off: the price.
  bool isPrice = false;

  /// It tells again, for one article, what was taken off.
  bool isDetail = false;

  late final List<String> parts = _partsOf(words);

  bool holds(Set<String> some) => parts.any(some.contains);

  /// The words of its name, wherever that stands.
  late final Set<String> namedParts = switch (name) {
    final name? => _partsOf(foldName(name).toUpperCase()).toSet(),
    null => parts.toSet(),
  };

  static List<String> _partsOf(String words) => [
    for (final part in words.split(_notInWord))
      if (part.isNotEmpty) part,
  ];

  static final _notInWord = RegExp('[^A-Z0-9%]+');
}

/// A thing bought, or a discount.
final class _Row {
  new(
    this.line, {
    required this.label,
    required this.amount,
    this.quantityMilli,
  }) : left = amount;

  final _Line line;
  final String label;
  final Money amount;
  int? quantityMilli;

  /// Where else its quantity and the price of one may be printed.
  final more = <String>[];

  /// What is left of the price once its discounts are taken off.
  Money left;

  /// The article right above a discount, and the one that it is of.
  _Row? under;
  _Row? of;
}

typedef _Tax = ({int rateBp, Money tax, Money? gross});

/// How much of a thing, and what that makes.
typedef _Weighed = ({int quantityMilli, Money amount, String text});

final class _Reading {
  new(
    List<String> texts,
    this.currency,
    this.country, {
    required this.isCurrencyPrinted,
  }) : _number = _numberOf(currency.storageExponent) {
    final isSigned =
        currency.code == 'EUR' && texts.any((it) => it.contains('€'));
    lines = [
      for (final text in texts)
        _read(
          isSigned
              ? text.replaceFirstMapped(_signReadAsEight, (it) => '${it[1]}€')
              : text,
        ),
    ];
    _join();
    _sort();
    _dropCodes();
    _fill();
    _takeOff();
  }

  final bool isCurrencyPrinted;
  final Currency currency;
  final String country;
  final RegExp _number;
  late final List<_Line> lines;

  static final _signReadAsEight = RegExp(r'(\d[.,]\d\d)8$');

  /// A whole amount as it is printed, with the decimals of the currency. A
  /// reader takes a zero for the letter O, and a one for l, I or a bar.
  static RegExp _numberOf(int exponent) {
    const digit = '[0-9OoIl|]';
    final decimals = exponent == 0 ? '' : '[.,] ?$digit{$exponent}';
    return RegExp(
      r'(?<![\p{L}\p{N}.,/-])(-\s?)?'
      '((?:$digit{1,3}(?:[ .]$digit{3})+|$digit{1,6})$decimals)'
      '(?!$digit|[.,/-]$digit|\\s?%)(-(?!\\d))?',
      unicode: true,
    );
  }

  _Line _read(String text) {
    final words = foldName(text)
        .toUpperCase()
        .replaceAllMapped(_dotted, (it) => it[0]!.replaceAll(_notLetter, ''))
        .replaceAll(_beforeTax, 'HT')
        .replaceFirst(_wornTotal, 'TOTAL ')
        .replaceFirstMapped(_apart, (it) => it[0]!.replaceAll(' ', ''))
        .replaceFirst(_countBefore, '')
        .replaceFirst(_wornToPay, 'A PAYER')
        .replaceFirst(_edgedTotal, 'TOTAL')
        .replaceFirstMapped(_howMany, (it) => '${it[1]} ');
    final line = _Line(text, words, [
      for (final match in _number.allMatches(text))
        if (_amountOf(match) case final amount?)
          (start: match.start, end: match.end, amount: amount),
    ]);
    _price(line);
    return line;
  }

  /// "H.T.", "T.V.A.", "T.T.C.".
  static final _dotted = RegExp(
    r'(?<![A-Z0-9])(?:H\W{0,2}T|T\W{0,2}V\W{0,2}A|T\W{0,2}T\W{0,2}C)(?![A-Z0-9])',
  );
  static final _notLetter = RegExp('[^A-Z]');

  /// "rotal", "fFotal": the first letter is the largest, and wears first.
  static final _wornTotal = RegExp(r'^(?:[A-Z]{0,2}OTAL|TOT\.?)(?![A-Z]) ?');
  static final _beforeTax = RegExp(r'\b(?:HORS (?:TAXES?|TVA)|HTVA)\b');

  /// "TOTAL TTC (2 ARTICLES) 15,50".
  static final _howMany = RegExp(
    r'^(TOTAL[A-Z ]*)\W+\d{1,3} ?(?:ARTICLES?|PRODUITS?|PIECES?)\b(?:\(S\))?\)?',
  );

  /// "1 ARTICLE TOTAL 8,50".
  static final _countBefore = RegExp(
    r'^\d{1,3} ?(?:ARTICLES?|PRODUITS?|PIECES?)\W+(?=TOTAL)',
  );

  /// "y, Total 48,00": the edge of the paper. An S is the one of a subtotal.
  static final _edgedTotal = RegExp(r'^[^S\d\s][^A-Z\d\s]? TOTAL\b');

  /// "X A payer", "D / payer": the edge again, and the first letter.
  static final _wornToPay = RegExp(r'^(?:\S{1,2} ){0,2}[A/4] PAYER\b');

  /// "T O T A L 8,50".
  static final _apart = RegExp(r'^[A-Z](?: [A-Z]){3,}\b');

  Money? _amountOf(RegExpMatch match) {
    final text = match[2]!;
    if (!text.contains(RegExp(r'\d'))) return null;
    final digits = text
        .replaceAll(RegExp('[Oo]'), '0')
        .replaceAll(RegExp('[Il|]'), '1')
        .replaceAll(RegExp('[^0-9]'), '');
    // The number of a card.
    if (digits.length > _longest) return null;
    final minor = int.parse(digits);
    // "CAFE - 2,50": a dash that stands apart only separates, but for a
    // discount.
    final sign = match[1];
    final isLess = sign == null
        ? match[3] != null
        : sign.length == 1 ||
              _isLess(_Line._partsOf(foldName(match.input).toUpperCase()));
    return Money(isLess ? -minor : minor, currency);
  }

  /// Whether these words take something from the price.
  static bool _isLess(List<String> parts) =>
      parts.any((it) => discountWords.contains(it) || it == 'BON') ||
      firstDiscountWords.contains(parts.firstOrNull);

  static bool _isDiscount(_Line line) =>
      line.holds(discountWords) ||
      firstDiscountWords.contains(line.parts.firstOrNull);

  static const _longest = 11;

  /// Finds the amount of the line, and how many were bought at which price.
  void _price(_Line line) {
    final last = line.amounts.lastOrNull;
    if (last == null) return;
    final tail = line.text.substring(last.end);
    if (_perUnit.hasMatch(tail)) return;
    if (_ends.hasMatch(tail)) {
      line.amount = last.amount;
      _count(line);
      return;
    }
    // "0,80 6 480AT": the price and the number of them were read, their product
    // was not.
    if (_priceAndCount.firstMatch(tail) case final match? when last.start > 0) {
      final count = int.parse(match[1]!.replaceAll(RegExp(r'[Il|\]]'), '1'));
      final minor = last.amount.minor * count; // one currency: of the receipt
      line
        ..amount = Money(minor, currency)
        ..quantityMilli = count * _milli;
    }
  }

  /// "0,80 6 4,80": the number stands between the two.
  void _count(_Line line) {
    if (line.amounts.length < 2) return;
    final [..., price, sum] = line.amounts;
    final between = line.text.substring(price.end, sum.start).trim();
    final count = int.tryParse(between.replaceAll(RegExp(r'^[Il|\]]$'), '1'));
    if (count != null && price.amount.minor * count == sum.amount.minor) {
      line.quantityMilli = count * _milli;
    }
  }

  /// "/kg", "€/L".
  static final _perUnit = RegExp(
    r'^\s?(?:€|EUR|DT|TND)?\s?/',
    caseSensitive: false,
  );

  /// What may follow the amount: the currency, and the letters of a tax or of
  /// what a meal card may pay.
  static final _ends = RegExp(
    r'^\s?(?:€|EUR|DT|TND)?[^\p{L}\p{N}]*(?:(?:\p{L}{1,2}|1)(?:[^\p{L}\p{N}]+|$)){0,3}$',
    unicode: true,
    caseSensitive: false,
  );
  static final _priceAndCount = RegExp(r'^\s+([1-9]\d?|[Il|\]])\s+\S{2,}');
  static const _milli = 1000; // not money: a quantity in thousandths

  /// "A 1X LAIT 1,50" over "A 5,50% ...": the letter of the tax stands before
  /// each name. One that begins most names and heads a tax is such a letter,
  /// and so is one that begins three when a number of pieces follows it in one.
  /// "M PROPRE" and three "T SHIRT" keep their own.
  void _dropCodes() {
    final end = lines.indexWhere(
      (line) => line.kind == _Kind.total && line.amount != null,
    );
    final things = [
      for (final line in lines.take(end < 0 ? lines.length : end))
        if (line.kind == _Kind.item && (line.amount != null || line.isUnread))
          line,
    ];
    final heads = {
      for (final line in lines)
        if (_codeBeforeRate.firstMatch(line.words) case final match?
            when match[2] != null || line.amounts.length > 1)
          match[1]!,
    };
    final all = [for (final line in things) ?_codeOf(line)];
    final counted = {
      for (final line in things) ?_codeBeforeCount.firstMatch(line.words)?[1],
    };
    final codes = {
      for (final code in all)
        if (heads.contains(code) ||
            counted.contains(code) && all.where((it) => it == code).length > 2)
          code,
    };
    final coded = [
      for (final line in things)
        if (codes.contains(_codeOf(line))) line,
    ];
    if (coded.length * 2 <= things.length) return;
    // "T SHIRT 10,00 T": the letter stands after the price.
    final after = coded.where(
      (line) => codes.contains(_codeAfter.firstMatch(line.words)?[1]),
    );
    if (after.length * 2 > coded.length) return;
    // What was taken off one is told under the total, by the same name.
    final told = [
      if (end >= 0)
        for (final line in lines.skip(end + 1))
          if ((line.kind == _Kind.item || line.kind == _Kind.other) &&
              codes.contains(_codeOf(line)))
            line,
    ];
    for (final line in [...coded, ...told]) {
      if (line.name case final name?) {
        final plain = name
            .replaceFirst(_letterFirst, '')
            .replaceFirst(_wornOne, '1X ');
        line
          ..name = plain
          ..quantityMilli ??= _quantityIn(plain);
      } else {
        line.plain = _read(
          line.text
              .replaceFirst(_letterFirst, '')
              .replaceFirst(_wornOne, '1X '),
        );
      }
    }
  }

  static String? _codeOf(_Line line) => _code.firstMatch(switch (line.name) {
    final name? => foldName(name).toUpperCase(),
    null => line.words,
  })?[1];
  static final _code = RegExp(r'^([A-Z])\s(?=[A-Z0-9])');
  static final _codeBeforeRate = RegExp(r'^([A-Z])\s\d{1,2}([.,]\d{1,2})?\s?%');
  static final _codeBeforeCount = RegExp(
    r'^([A-Z])\s(?:\d{1,2}\s?[X×]|[1IL|]\s?[%Y]|[ILT|]\s?X)\s+[A-Z]{2}',
  );
  static final _codeAfter = RegExp(r'\d\s?(?:€|EUR|DT|TND)?\s?([A-Z])\W*$');
  static final _letterFirst = RegExp(r'^\p{L}\s+', unicode: true);

  /// "1X" before a name, when it was misread: "IX", "1%", "TX".
  static final _wornOne = RegExp(
    r'^(?:[1Il|]\s?[Xx×%YŸ]|T\s?[Xx×%])\s+(?=\p{L}{2})',
    unicode: true,
  );

  /// "FONTAINE EAU" over "6 X 1,24 EUR 7,44 EUR", or over a bar code and its
  /// price: one article.
  void _join() {
    for (var at = 1; at < lines.length; at++) {
      final (line, above) = (lines[at], lines[at - 1]);
      if (line.amount == null ||
          !(_barCode.hasMatch(line.text) ||
              line.amounts.length > 1 && _times.hasMatch(line.text)) ||
          line.text.replaceAll(_currencyWord, ' ').contains(_twoLettersOfAny) ||
          above.amounts.isNotEmpty ||
          above.name != null ||
          above.text.startsWith('>>') ||
          _letters.allMatches(above.text).length < 2 ||
          _isTotal(above) ||
          _isPayment(above) ||
          _date.hasMatch(_inFigures(above.words)) ||
          above.holds(neverItems)) {
        continue;
      }
      line.name = above.text;
      above.isName = true;
    }
  }

  static final _barCode = RegExp(r'(?<!\d)\d{8,14}(?!\d)');
  static final _currencyWord = RegExp(
    r'(?<!\p{L})(?:EUR|DT|TND|KG)(?!\p{L})',
    caseSensitive: false,
    unicode: true,
  );
  static final _twoLettersOfAny = RegExp(r'\p{L}{2}', unicode: true);

  /// "Total 65,62 / Bon immediat 12,09 / Reste a payer 53,53": the first was
  /// before the discount, and the last is the price. A voucher is no discount.
  void _takeOff() {
    for (final (at, line) in lines.indexed) {
      final before = line.amount;
      if (line.kind != _Kind.total || before == null) continue;
      final taken = <_Line>[];
      for (final next in lines.skip(at + 1)) {
        final amount = next.amount;
        if (amount == null) {
          if (_cutAmount.hasMatch(next.text)) break;
          continue;
        }
        if (next.kind == _Kind.item && _isTakenOff(next)) {
          taken.add(next);
          continue;
        }
        final off = _sum([for (final one in taken) one.amount!.abs()]);
        if (taken.isNotEmpty &&
            next.kind == _Kind.total &&
            next.holds(const {'RESTE', 'NET', 'PAYER'}) &&
            before == amount + off) {
          line.kind = _Kind.other;
          next.isPrice = true;
          for (final one in taken) {
            one.amount = -one.amount!.abs();
          }
          _findDetails(taken, off);
        }
        break;
      }
    }
  }

  /// The discounts of the whole receipt, and what each article had of them.
  final _taken = <_Line>{};
  final _details = <({_Line line, _Line? under})>[];

  /// Under what was paid they are told one by one, with their sum at the end.
  void _findDetails(List<_Line> taken, Money off) {
    _taken.addAll(taken);
    final end = lines.lastIndexWhere(
      (it) =>
          it.amount == off &&
          !taken.contains(it) &&
          it.words.startsWith('TOTAL') &&
          _isDiscountTotal(it),
    );
    if (end < 0) return;
    var rest = off;
    for (var at = end - 1; at > 0 && !rest.isZero; at--) {
      final line = lines[at];
      if (taken.contains(line) || line.isPrice) return _details.clear();
      final amount = line.amount;
      if (amount == null) continue;
      rest = rest - amount.abs();
      if (rest.isNegative) return _details.clear();
      final under = lines[at + 1];
      _details.insert(0, (line: line, under: at + 1 < end ? under : null));
    }
    if (!rest.isZero) return _details.clear();
    for (final one in _details) {
      one.line.isDetail = true;
    }
  }

  static bool _isDiscountTotal(_Line line) =>
      line.holds(const {'BON', 'BONS', 'IMMEDIAT', 'IMMEDIATS'}) ||
      line.holds(discountWords);

  void _sort() {
    final hasTotal = lines.any(_isTotal);
    var isAfterTotal = !hasTotal;
    var hasItems = false;
    var isPaid = false;
    for (final line in lines) {
      if (line.isName) continue;
      line
        ..tax = _taxOf(line)
        ..weighed = _weighedOf(line.text);
      if (_isTotal(line)) {
        line.kind = _Kind.total;
        isAfterTotal = true;
      } else if (currency.code == 'TND' && line.holds(const {'TIMBRE'})) {
        line.kind = _Kind.stamp;
      } else if (_isPayment(line, isUnder: hasTotal && isAfterTotal) ||
          isAfterTotal && _isChange(line)) {
        // One pays once all is bought, also when the total was not read.
        isPaid |= line.amount != null;
        if (isAfterTotal) line.kind = _Kind.payment;
      } else if (!isPaid &&
          !_startsWith(_withoutCount(line.words), totalWords) &&
          !line.holds(neverItems) &&
          !_isPartly(line) &&
          line.weighed == null &&
          (!_isLoyalty(line) || (line.amount?.isNegative ?? false)) &&
          line.tax == null) {
        // "-30% -5,00" is a discount without a name.
        if (_letters.allMatches(_labelOf(line)).length >= 2 ||
            (line.amount?.isNegative ?? false) && line.text.contains('%')) {
          line.kind = _Kind.item;
          line.isUnread =
              hasItems && line.amount == null && _cutAmount.hasMatch(line.text);
          hasItems |= line.amount != null;
        }
      }
    }
  }

  /// A pump prints the litres, then the price of one, and no product: it is
  /// worked out, and kept only when the receipt prints it somewhere.
  void _fill() {
    for (var at = 1; at < lines.length; at++) {
      final price = _priceOfOne.firstMatch(lines[at].text);
      final count = _countAlone.firstMatch(lines[at - 1].text);
      if (price == null || count == null) continue;
      final decimals = count[2]!.length + price[2]!.length;
      final product =
          int.parse('${count[1]}${count[2]}') *
          int.parse('${price[1]}${price[2]}') *
          _tens(currency.storageExponent);
      final unit = _tens(decimals);
      final amount = Money((product + unit ~/ 2) ~/ unit, currency);
      final name = lines
          .take(at - 1)
          .toList()
          .reversed
          .take(3)
          .where(
            (line) =>
                line.kind == _Kind.item &&
                line.amount == null &&
                !line.holds(const {'POMPE'}),
          )
          .firstOrNull;
      if (name == null || lines.every((line) => line.amount != amount)) {
        continue;
      }
      name
        ..amount = amount
        ..quantityMilli = int.parse('${count[1]}${count[2]!.padRight(3, '0')}')
        ..ofOneLitre = lines[at].text
        ..isUnread = false;
    }
  }

  static int _tens(int exponent) => int.parse('1${'0' * exponent}');
  static final _priceOfOne = RegExp(
    r'^\D{0,3}(\d{1,2})[.,](\d{3})\s?(?:€|EUR|DT|TND)?\s?/',
    caseSensitive: false,
  );
  static final _countAlone = RegExp(
    r'^\D{0,3}(\d{1,3})[.,](\d{2,3})\s?(?:L|LITRES?)?$',
    caseSensitive: false,
  );

  /// "DONT ECO-PARTICIPATION 0,04", and "Dt" where the money is no dinar.
  bool _isPartly(_Line line) =>
      line.parts.firstOrNull == 'DONT' ||
      line.parts.firstOrNull == 'DT' && currency.code != 'TND';

  static bool _isLoyalty(_Line line) => line.holds(const {'FIDELITE'});

  /// "CARTE POSTALE" is bought, and so is a "CARTE CADEAU" unless it is
  /// [isUnder] the total.
  static bool _isPayment(_Line line, {bool isUnder = false}) =>
      _startsWith(line.words, paymentWords) &&
      !_isLoyalty(line) &&
      (!line.holds(neverPayments) ||
          isUnder && line.holds(const {'CADEAU'}) ||
          (line.amount?.isNegative ?? false) && line.holds(paidPartWords));

  static bool _isChange(_Line line) =>
      line.holds(changeWords) || line.words.startsWith('MONNAIE');

  /// Digits at the end, as an amount has them: "Nombre de lignes: 11" is none.
  static final _cutAmount = RegExp(r'(?:\d\s?[.,]\s?\d?|\d{3,})\D{0,5}$');
  static final _cutPrice = RegExp(r'\d\s?[.,]\s?\d?\D{0,5}$');

  static bool _isTotal(_Line line) =>
      _startsWith(_withoutCount(line.words), totalWords) &&
      !line.holds(neverTotal) &&
      // "TOTAL NET" is the price before tax, "NET A PAYER" is not.
      (!line.holds(const {'NET'}) ||
          line.holds(const {'PAYER', 'REGLER', 'TTC'}));

  /// "2 TOTAL": how many things were bought.
  static String _withoutCount(String text) =>
      text.replaceFirst(RegExp(r'^\d{1,3}\s?(?=\p{L})', unicode: true), '');

  /// One letter of a long word may be misread: "rotal".
  static bool _startsWith(String text, List<String> some) => some.any((word) {
    if (text.length < word.length ||
        text.length > word.length &&
            RegExp('[A-Z0-9]').hasMatch(text[word.length])) {
      return false;
    }
    var wrong = 0;
    for (var at = 0; at < word.length; at++) {
      if (text[at] != word[at]) wrong++;
    }
    return wrong == 0 ||
        wrong == 1 &&
            word.length >= 5 &&
            !lookalikes.contains(text.substring(0, word.length));
  });

  ReceiptDraft draft({required PayeeFinder payees, required Day today}) {
    final (:total, :proof, :end, :isAmbiguous, :payments) = _total();
    return ReceiptDraft._(
      currency: currency,
      isCurrencyPrinted: isCurrencyPrinted,
      payeeId: _payee(payees),
      shop: _shopSaid(),
      shopKeys: shopKeysOf([for (final line in lines) line.text]),
      day: _day(today),
      total: total,
      isAmbiguous: isAmbiguous,
      proof: proof,
      stampDuty: _stamp(lines),
      vat: [
        for (final line in lines)
          if (line.tax case (:final rateBp, :final tax, gross: _))
            (rateBp: rateBp, amount: tax),
      ],
      payments: payments,
      items: _items(end),
      unread: lines.take(end).where((line) => line.isUnread).length,
    );
  }

  static Money? _stamp(Iterable<_Line> some) => some
      .where((line) => line.kind == _Kind.stamp)
      .map((line) => line.amount)
      .nonNulls
      .firstOrNull;

  static ReceiptPayment? _paidBy(_Line line) => switch (line.amount) {
    null => null,
    final amount => (
      label: _labelOf(line),
      amount:
          _isChange(line) && !amount.isNegative ||
              amount.isNegative && line.holds(paidPartWords)
          ? -amount
          : amount,
    ),
  };

  /// Things are bought above the total: what is under it is taxes, ways to pay
  /// and good news.
  List<ReceiptItem> _items(int end) => _itemsTo[end] ??= _itemsAbove(end);
  final _itemsTo = <int, List<ReceiptItem>>{};

  List<ReceiptItem> _itemsAbove(int end) {
    final rows = <_Row>[];
    int? above;
    String? aboveText;
    // The article that a discount right under it is of.
    _Row? last;
    final unread = <_Row>[];
    final weighed = <({_Weighed it, int at})>[];
    // The article of the line just above.
    _Row? near;
    final counted = <({_Row row, int quantity, String text, int at})>[];
    String? shop;
    for (final line in lines.take(end)) {
      final over = near;
      near = null;
      if (line.weighed case final it?) {
        weighed.add((it: it, at: rows.length));
        above = null;
        continue;
      }
      final own = _quantity(line);
      if (line.kind != _Kind.item) {
        if (own != null && over != null && _isCounted(over, own, line.text)) {
          counted.add((
            row: over,
            quantity: own,
            text: line.text,
            at: rows.length,
          ));
          above = null;
          continue;
        }
        above = own;
        aboveText = line.text;
        if (line.amount != null || line.holds(const {'SOUS'})) last = null;
        continue;
      }
      if (line.amount case final amount?) {
        final isOff = _isDiscount(line) || amount.isNegative;
        final row = _Row(
          line,
          label: _labelOf(line),
          amount: isOff && !amount.isNegative ? -amount : amount,
          quantityMilli: own ?? line.quantityMilli ?? above,
        );
        row.more.addAll([?line.ofOneLitre, if (above != null) ?aboveText]);
        if (!isOff) {
          last = near = row;
        } else if (!_taken.contains(line)) {
          row.under = last;
        }
        rows.add(row);
      } else {
        // Its amount was not read: what is under it is of nothing above it.
        last = null;
        // Above the first article the head of the receipt stands too, and
        // "REMISE LEA PLUS" is not of it. What ends as a price does is no head.
        if (line.text.startsWith('>>')) {
          // The title of a shelf.
        } else if (rows.isEmpty &&
            !_cutPrice.hasMatch(line.text) &&
            (_isAtTill(line) ||
                !_cutAmount.hasMatch(line.text) &&
                    (_isHead(line) ||
                        line.text.contains(shop ??= _shop() ?? '')))) {
          unread.removeWhere((one) => !_cutPrice.hasMatch(one.line.text));
        } else {
          unread.add(
            _Row(line, label: _labelOf(line), amount: Money.zero(currency)),
          );
        }
      }
      above = null;
    }
    for (final (:row, :quantity, :text, :at) in counted) {
      // It can be of the one under it just as well: then nobody knows.
      if (rows.elementAtOrNull(at) case final next?
          when _isCounted(next, quantity, text)) {
        continue;
      }
      row
        ..quantityMilli = quantity
        ..more.add(text);
    }
    _weighIn(rows, weighed);
    _tie(rows, unread);
    _spread(rows, unread);
    final bare = withoutCodes([for (final row in rows) row.label]);
    final names = [
      for (final (at, row) in rows.indexed)
        if (_isPumped(row)) repairedFuel(bare[at]) else repairedName(bare[at]),
    ];
    return [
      for (final (at, row) in rows.indexed)
        (
          label: names[at],
          printed: row.label,
          amount: row.amount,
          quantityMilli: row.quantityMilli,
          unit: _oneOf(row)?.unit,
          unitPrice: _oneOf(row)?.price,
          discountOf: switch (row.of) {
            final of? => rows.indexOf(of),
            null => null,
          },
        ),
    ];
  }

  /// Whether the [quantity] of a line of its own, and the price in its [text],
  /// make what [row] cost. One that has a number already needs no other.
  bool _isCounted(_Row row, int quantity, String text) =>
      (row.quantityMilli ?? _milli) == _milli &&
      quantity != _milli &&
      _priceIn(text, quantity, row.amount) != null;

  /// Whether it was bought by the litre: a fuel, or something in bulk.
  bool _isPumped(_Row row) =>
      row.line.ofOneLitre != null ||
      row.more.any(_litres.hasMatch) ||
      _oneOf(row)?.unit == ReceiptUnit.litre;

  /// The price in [text] that makes the [amount] with the [quantity], to half
  /// the smallest unit.
  Decimal? _priceIn(String text, int quantity, Money amount) {
    for (final match in _anyPrice.allMatches(text)) {
      final price = Decimal.parse('${match[1]}.${match[2]}');
      // In its smallest units, of which half may be lost.
      final worth = (Decimal.fromInt(quantity) * price).shift(
        currency.storageExponent - 3,
      );
      final off = (worth - Decimal.fromInt(amount.abs().minor)).abs();
      if (off * Decimal.fromInt(2) <= Decimal.one) return price;
    }
    return null;
  }

  /// The price of one is printed where the quantity is, and makes the amount
  /// with it: no other number is shown as a price.
  ({ReceiptUnit unit, Decimal price})? _oneOf(_Row row) {
    final quantity = row.quantityMilli;
    if (quantity == null || quantity == 0 || quantity == _milli) return null;
    for (final text in [...row.more, (row.line.plain ?? row.line).text]) {
      final price = _priceIn(text, quantity, row.amount);
      if (price == null) continue;
      final unit = row.line.ofOneLitre != null || _isOfLitres(text, quantity)
          ? ReceiptUnit.litre
          : _isWeighed(text, quantity)
          ? ReceiptUnit.kilogram
          : quantity % _milli == 0
          ? ReceiptUnit.piece
          : null;
      return unit == null ? null : (unit: unit, price: price);
    }
    return null;
  }

  /// Whether the [quantity] in [text] is a weight: "RIZ 5KG 2 x 4,50" counts
  /// bags, whatever one of them weighs.
  bool _isWeighed(String text, int quantity) =>
      _ofOneKilogram.hasMatch(text) ||
      (quantity % _milli == 0
          ? _holds(_someKilograms, text, quantity)
          : _kilograms.hasMatch(text));

  bool _isOfLitres(String text, int quantity) =>
      _ofOneLitre.hasMatch(text) ||
      (quantity % _milli == 0
          ? _holds(_someLitres, text, quantity)
          : _litres.hasMatch(text));

  /// Whether what is measured in [text] is the [quantity] itself, and is not
  /// what one of some things holds.
  bool _holds(RegExp measured, String text, int quantity) => measured
      .allMatches(text)
      .any(
        (it) =>
            Decimal.parse((it[1] ?? it[2]!).replaceAll(',', '.')) *
                Decimal.fromInt(_milli) ==
            Decimal.fromInt(quantity),
      );

  static final _anyPrice = RegExp(
    r'(?<![\d.,])(\d{1,5})\s?[.,]\s?(\d{2,3})(?!\d)',
  );
  static final _kilograms = RegExp(r'\d\s?k[gaq9]\b', caseSensitive: false);
  static final _ofOneKilogram = RegExp(r'/\s?k[gaq9]\b', caseSensitive: false);
  static final _ofOneLitre = RegExp(r'/\s?l(?:itre)?\b', caseSensitive: false);

  /// "2 kg x 4,50", or the three places of a scale, "2,000 kg": the 2KG of
  /// "2 x RIZ 2KG 4,50" are what one pack holds.
  static RegExp _measuredIn(String unit) => RegExp(
    r'(?<![\d.,])(?:'
    '(\\d{1,3}(?:[.,]\\d{1,3})?)\\s?$unit\\s*[x×*]\\s?\\d{1,3}[.,]\\d{2}'
    '|(\\d{1,3}[.,]\\d{3})\\s?$unit\\b)',
    caseSensitive: false,
  );
  static final RegExp _someKilograms = _measuredIn('k[gaq9]');
  static final RegExp _someLitres = _measuredIn('l(?:itres?)?');
  static final _litres = RegExp(
    r'^\D{0,3}\d{1,3}[.,]\d{1,3}\s?l(?:itres?)?\b|/\s?l(?:itre)?\b',
    caseSensitive: false,
  );

  /// What was weighed is told over the article in one shop, and under it in
  /// another: it is of the one whose price it makes, to the smallest unit, and
  /// of neither when it makes both.
  static void _weighIn(List<_Row> rows, List<({_Weighed it, int at})> weighed) {
    for (final (:it, :at) in weighed) {
      final made = [
        for (final near in [at, at - 1])
          if (near >= 0)
            if (rows.elementAtOrNull(near) case final row?
                when (row.amount - it.amount).minor.abs() <= 1)
              row,
      ];
      // "1X" of what is weighed is one piece of it.
      if (made case [final row]
          when row.quantityMilli == null || row.quantityMilli == _milli) {
        row
          ..quantityMilli = it.quantityMilli
          ..more.add(it.text);
      }
    }
  }

  /// A discount is of the article that it names, or else of the one just above
  /// it when others follow: under the last one it may be of all. It never takes
  /// more than the article cost. One that names an [unread] article is of none.
  void _tie(List<_Row> rows, List<_Row> unread) {
    final articles = rows.where((row) => !row.amount.isNegative).toList();
    for (final row in rows) {
      if (!row.amount.isNegative || _taken.contains(row.line)) continue;
      final words = {
        for (final part in row.line.parts)
          if (_isWord(part) &&
              !discountWords.contains(part) &&
              !rewardWords.contains(part) &&
              !part.startsWith('ANNUL'))
            part,
      };
      // "COCA 1L5" is not "COCA 33CL".
      final sizes = _sizesOf(row);
      bool isOther(_Row one) {
        final own = _sizesOf(one);
        return sizes.isNotEmpty && own.isNotEmpty && !sizes.any(own.contains);
      }

      bool holdsWords(_Row one) =>
          words.isNotEmpty && one.line.namedParts.containsAll(words);
      bool isNamed(_Row one) => holdsWords(one) && !isOther(one);
      final marks = row.line.parts.where(_mark.hasMatch);
      bool isExact(_Row one) =>
          isNamed(one) &&
          (sizes.isEmpty
              ? one.line.namedParts.containsAll(marks)
              : _sizesOf(one).containsAll(sizes));
      // "YAOURTS" for "YAOURT", "NAT" for "NATURE": enough to doubt.
      bool isNear(_Row one) => words.any(
        (word) => one.line.namedParts.any(
          (part) =>
              part.length >= _shortest &&
              word.length >= _shortest &&
              (part.startsWith(word) || word.startsWith(part)),
        ),
      );
      final named = articles.where(isNamed).toList();
      final exact = articles.where(isExact).toList();
      final under = row.under;
      final of =
          under != null &&
              isNamed(under) &&
              (isExact(under) || exact.isEmpty && !unread.any(isExact))
          ? under
          : unread.any(isNamed)
          ? null
          : exact.length == 1
          ? exact.single
          // Another size of what it names: then it is of no looser name.
          : exact.isEmpty &&
                [
                  ...articles,
                  ...unread,
                ].any((one) => holdsWords(one) && isOther(one))
          ? null
          : named.length == 1
          ? named.single
          : named.isEmpty &&
                under != null &&
                under != articles.lastOrNull &&
                !(isNear(under) && isOther(under)) &&
                (isNear(under) || ![...articles, ...unread].any(isNear))
          ? under
          : null;
      if (of != null && !(of.left + row.amount).isNegative) {
        row.of = of;
        of.left = of.left + row.amount;
      }
    }
  }

  /// What was taken off under the total goes to the articles that are told
  /// under what was paid, the same to each of those with one name.
  void _spread(List<_Row> rows, List<_Row> unread) {
    final whole = [
      for (final row in rows)
        if (_taken.contains(row.line)) row,
    ];
    if (whole.isEmpty) return;
    var rest = _sum([for (final row in whole) row.amount]);
    for (final (:line, :under) in _details) {
      final own = _namesakes(rows, unread, _labelOf(line));
      final some = own.isNotEmpty || under == null || under.amount != null
          ? own
          : _namesakes(rows, unread, (under.plain ?? under).text);
      final off = -line.amount!.abs();
      if (some.isEmpty || (_leftOf(some) + off).isNegative) continue;
      final parts = off.split(some.length);
      if (some.indexed.any((it) => (it.$2.left + parts[it.$1]).isNegative)) {
        continue;
      }
      for (final (at, of) in some.indexed) {
        of.left = of.left + parts[at];
        rows.insert(
          rows.indexOf(of) + 1,
          _Row(
            line,
            label: own.isEmpty ? _labelOf(line) : whole.first.label,
            amount: parts[at],
          )..of = of,
        );
      }
      rest = rest - off;
    }
    if (rest == _sum([for (final row in whole) row.amount])) return;
    rows.removeWhere(whole.contains);
    if (!rest.isZero) {
      rows.add(_Row(whole.first.line, label: whole.first.label, amount: rest));
    }
  }

  Money _leftOf(List<_Row> some) => _sum([for (final one in some) one.left]);

  /// The articles that a [label] names, whole or cut: none when it can be two
  /// that differ.
  static List<_Row> _namesakes(
    List<_Row> rows,
    List<_Row> unread,
    String label,
  ) {
    final name = _bareName(label);
    if (name.length < _shortest) return const [];
    final some = [
      for (final row in [...rows, ...unread])
        if (!row.amount.isNegative)
          if (_bareName(row.label) case final other
              when other.length >= _shortest &&
                  (other.startsWith(name) || name.startsWith(other)))
            row,
    ];
    return !some.any(unread.contains) &&
            {for (final row in some) _bareName(row.label)}.length == 1
        ? some
        : const [];
  }

  static const _shortest = 4;

  /// "T42", "2E": a mark with figures, that is no size.
  static final _mark = RegExp(r'^(?=.*\d)(?=.*[A-Z])[A-Z0-9]+$');

  /// "1L5", "1,5L", "33 CL", "500G": in thousandths of a millilitre, or of a
  /// gram. "6X1L" is of 1 litre, and of 6. What was weighed is no size, and
  /// "0,50L" is one though it is written as a price is.
  static Set<(bool, int)> _sizesOf(_Row row) {
    final line = row.line;
    final name =
        line.name ?? line.text.substring(0, line.amounts.lastOrNull?.start);
    return {
      for (final it in _size.allMatches(foldName(name).toUpperCase()))
        if (_unit[it[4]] case (:final isVolume, :final milli)
            when it[4] != 'KG' || it[3]?.length != 3)
          for (final many in {1, int.parse(it[1] ?? '1')})
            (
              isVolume,
              many *
                  (int.parse(it[2]!) * milli +
                      int.parse((it[3] ?? it[5] ?? '').padRight(3, '0')) *
                          milli ~/
                          _milli),
            ),
    };
  }

  static final _size = RegExp(
    r'(?<![\d.,/])(?:(\d{1,2})\s?X\s?)?(\d{1,4})(?:[.,](\d{1,3}))?\s?'
    r'(ML|CL|L|KG|G|GR)(\d{1,2})?(?![A-Z0-9])(?!\s?[X*]\s?\d)',
  );
  static const Map<String, ({bool isVolume, int milli})> _unit = {
    'ML': (isVolume: true, milli: 1000), // not money: a size
    'CL': (isVolume: true, milli: 10000),
    'L': (isVolume: true, milli: 1000000),
    'G': (isVolume: false, milli: 1000), // not money: a size
    'GR': (isVolume: false, milli: 1000), // not money: a size
    'KG': (isVolume: false, milli: 1000000),
  };

  /// Without "(X2)" or "(Lot de 2)" at its end.
  static String _bareName(String label) =>
      foldName(label.replaceFirst(RegExp(r'\s*\([^)]*\)?\s*$'), ''))
          .toUpperCase()
          .replaceAll(RegExp('[^A-Z0-9]'), '');

  /// "2 x 1,50", "0,350 kg x 12,90".
  static int? _quantity(_Line line) {
    return _quantityIn((line.plain ?? line).text);
  }

  static int? _quantityIn(String text) {
    final match = _times.firstMatch(text) ?? _timesName.firstMatch(text);
    if (match == null) return null;
    final whole = int.parse(match[1]!);
    return whole * _milli + int.parse((match[2] ?? '').padRight(3, '0'));
  }

  /// The price of one follows: "2+1,3X500G" and "6X1,50L" are names.
  static final _times = RegExp(
    r'(?<![\d.,])(\d{1,3})(?:[.,](\d{1,3}))?\s?(?:kg|l|g)?\s?[x×*]\s?'
    r'(?=\d{1,4}\s?[.,]\s?\d{2,3}(?!\d|[.,]\d|\s?(?:[CM]?L|K?G|[CM]?M)(?!\p{L})))',
    caseSensitive: false,
    unicode: true,
  );

  /// "0,175kg X 6,99Eur/kg", alone in its line. A "g" is read as an "a".
  _Weighed? _weighedOf(String text) {
    final match = _weight.firstMatch(text);
    if (match == null) return null;
    final quantity =
        int.parse(match[1]!) * _milli + int.parse(match[2]!.padRight(3, '0'));
    final more = match[4]!.length - currency.storageExponent;
    final unit = _milli * _tens(max(0, more));
    final product =
        quantity * int.parse('${match[3]}${match[4]}') * _tens(max(0, -more));
    return (
      quantityMilli: quantity,
      amount: Money((product + unit ~/ 2) ~/ unit, currency),
      text: text,
    );
  }

  static final _weight = RegExp(
    r'^(\d{1,3})[.,](\d{1,3})\s?(?:k[gaq9]|l)?\s?[x×*][\s_]*'
    r'(\d{1,4})\s?[.,]\s?(\d{2,3})\s?(?:€|EUR|DT|TND)?\s?/\s?(?:k[gaq9]|l)\W*$',
    caseSensitive: false,
  );

  /// "25,00 x SP95 45,00".
  static final _timesName = RegExp(
    r'^(\d{1,3})(?:[.,](\d{1,3}))?\s?[x×*]\s+(?=\p{L}{2})',
    caseSensitive: false,
    unicode: true,
  );

  /// The words before the amounts, or between them: "2 x 1,50 PAIN 3,00".
  static String _labelOf(_Line of) {
    final line = of.plain ?? of;
    if (line.name case final name?) {
      return name.trim().replaceFirst(_timesName, '');
    }
    if (_timesName.firstMatch(line.text) case final match?) {
      final sum = line.amounts.where((it) => it.start >= match.end).firstOrNull;
      return line.text
          .substring(match.end, sum?.start ?? line.text.length)
          .trim();
    }
    final times = _times.firstMatch(line.text);
    var amounts = line.amounts;
    var start = 0;
    if (times != null && times.start == 0) {
      amounts = [
        for (final one in amounts)
          if (one.end >= times.end) one,
      ];
      start = amounts.firstOrNull?.end ?? times.end;
      amounts = amounts.skip(1).toList();
    }
    final end = times != null && times.start > 0
        ? times.start
        : amounts.firstOrNull?.start ?? line.text.length;
    return line.text.substring(start, end).replaceFirst(_signsLast, '').trim();
  }

  /// Of "PAIN 2 x", and never the last letter of "Sucre roux".
  static final _signsLast = RegExp(
    r'(?:(?<!\p{Ll})x|[\s:.*×|])+$',
    unicode: true,
  );

  Money _sum(Iterable<Money> all) =>
      all.fold(Money.zero(currency), (one, two) => one + two);

  Money _bought(int end) => _sum([for (final one in _items(end)) one.amount]);

  /// Rules 4 and 6. A total is proven when something else on the paper adds up
  /// to it, and nothing that was read says otherwise.
  _Total _total() {
    final found = [
      for (final (at, line) in lines.indexed)
        if (line.kind == _Kind.total)
          if (_amountOfTotal(at) case (:final amount, :final isAmbiguous))
            _weigh(at, amount, isAmbiguous: isAmbiguous),
    ];
    if (found.isEmpty) return _withoutTotal();
    if (_against(found) case final other?) return other;

    // Under a payment stands its slip, or what was left to pay: never the
    // price, and never more than it.
    final slips = found.where((one) => _isUnderPayment(one.at));
    final own = [
      for (final one in found)
        if (!_isUnderPayment(one.at) &&
            slips.every((slip) => slip.amount <= one.amount))
          one,
    ];
    final proven = own.where((one) => one.proofs > 0).toList();
    if (proven.isEmpty) {
      final some = own.isEmpty ? found : own;
      if ({for (final one in some) one.amount}.length > 1) {
        // Several, and nothing tells which: the field stays empty.
        return (
          total: null,
          proof: TotalProof.none,
          end: found.first.at,
          isAmbiguous: false,
          payments: _allPayments,
        );
      }
      final isAlone =
          own.isNotEmpty &&
          own.length == found.length &&
          !own.last.isDenied &&
          _addsUp(own.last, found);
      return _say(some.last, isAlone ? TotalProof.alone : TotalProof.doubtful);
    }

    // What was paid has the last word: a thing bought may have been misread.
    // Of two that were paid the first is the price; of two that only the things
    // bought prove, a discount stands between them.
    final paid = proven.where((one) => one.paid != null).toList();
    final some = paid.isEmpty ? proven : paid;
    final most = some.map((one) => one.proofs).reduce((a, b) => a > b ? a : b);
    final best = some.where((one) => one.proofs == most);
    final one = paid.isEmpty ? best.last : best.first;

    bool differs(_Candidate it) => it.amount != one.amount;
    final isCertain =
        !one.isDenied &&
        // The things bought say another.
        (one.isBought || !own.any((it) => it.isBought && differs(it))) &&
        _addsUp(one, found);
    return _say(one, isCertain ? TotalProof.proven : TotalProof.doubtful);
  }

  /// The things bought make an amount that no line of a total has, and what was
  /// paid or the taxes make it too: a figure of the total was misread.
  _Total? _against(List<_Candidate> found) {
    final at = found.first.at;
    final sum = _bought(at) + (_stamp(lines.take(at)) ?? Money.zero(currency));
    if (_items(at).isEmpty ||
        found.any((one) => one.amount == sum || one.proofs > 0)) {
      return null;
    }
    final paid = _paymentsOf(at, sum);
    return paid == null && !_taxed.contains(sum)
        ? null
        : (
            total: sum,
            proof: TotalProof.doubtful,
            end: at,
            isAmbiguous: false,
            payments: paid ?? _allPayments,
          );
  }

  _Total _say(_Candidate one, TotalProof proof) => (
    total: one.amount,
    proof: proof,
    end: one.at,
    isAmbiguous: one.isAmbiguous && proof != TotalProof.proven,
    payments: one.paid ?? _allPayments,
  );

  /// By line, for the lines of payments.
  late final List<ReceiptPayment?> _paid = [
    for (final line in lines)
      if (line.kind == _Kind.payment) _paidBy(line) else null,
  ];

  List<ReceiptPayment> get _allPayments => _paid.nonNulls.toList();

  bool _isUnderPayment(int at) => _firstPaid >= 0 && _firstPaid < at;
  late final int _firstPaid = lines.indexWhere(
    (it) =>
        (it.kind == _Kind.payment || _isPayment(it)) &&
        !_isChange(it) &&
        (it.amount == null
            ? it.kind == _Kind.payment && _cutAmount.hasMatch(it.text)
            : !_paidBy(it)!.amount.isNegative),
  );

  /// Whether all that is printed around the total [one] is accounted for: each
  /// other total, what was taken away, what was paid, and what stands under it.
  /// A list of bad words is never complete, so what is not understood takes the
  /// certainty away.
  bool _addsUp(_Candidate one, List<_Candidate> found) =>
      !one.amount.isNegative &&
      !_givesBack &&
      !lines.any(
        (it) =>
            foreignSigns.hasMatch(it.text) ||
            foreignNearAmount.hasMatch(it.text) ||
            // A small euro sign is read as a pound.
            _pound.hasMatch(it.text) && !_hasSign ||
            it.holds(insuranceWords) && !it.holds(const {'ACCEPTONS'}),
      ) &&
      found.every((other) => _isExplained(other, one)) &&
      lines.take(one.at).every((line) => _isPartOf(line, one)) &&
      (one.paid ?? const []).every((it) => _isKnownWay(it.label)) &&
      _hasNoMore(one);

  static final _pound = RegExp(r'£\s?\d|\d\s?£');
  late final bool _hasSign = lines.any(
    (it) => it.text.contains('€') || it.words.contains('EUR'),
  );

  bool _isExplained(_Candidate other, _Candidate one) {
    if (other.amount == one.amount || other.amount.isZero) return true;
    final stamp = _stamp(lines);
    if (stamp != null && other.amount + stamp == one.amount) return true;
    // Between the two stands what was taken off, or added.
    if (other.at < one.at) return one.isBought;
    // The slip of a card, or what was left after each payment.
    var rest = one.amount;
    for (final part in one.paid ?? const <ReceiptPayment>[]) {
      rest = rest - part.amount;
      if (other.amount == part.amount || other.amount == rest) return true;
    }
    return false;
  }

  /// What stands above the total. An amount that was taken away and is no
  /// discount, printed with its minus or not, was paid in another way: what is
  /// left is not what was spent. So was a part of a sub-total that the things
  /// bought do not explain.
  bool _isPartOf(_Line line, _Candidate one) {
    final amount = line.amount;
    // One pays under the total: what stands above it was read as another line.
    if (line.kind != _Kind.item && _isPayment(line)) {
      return amount == null
          ? !_cutAmount.hasMatch(line.text)
          : amount == one.amount;
    }
    if (amount == null) return true;
    if (amount.isNegative || line.kind == _Kind.item && _isDiscount(line)) {
      return _isTakenOff(line);
    }
    return !line.holds(const {'SOUS'}) || amount <= one.amount || one.isBought;
  }

  /// Beside a word of a payment no other word makes a discount of it, and a
  /// rate alone does not either: "ACOMPTE 30%".
  bool _isTakenOff(_Line line) {
    if (line.holds(const {'TR'}) ||
        line.parts
            .map(_asRead)
            .any((it) => formerPayments.any(it.startsWith))) {
      return false;
    }
    if (_isDiscount(line) || line.holds(rewardWords) || _isVoid(line)) {
      return true;
    }
    final names = {
      for (final one in lines)
        if (one.kind == _Kind.item && one != line) ...one.parts,
    };
    return line.text.contains('%') &&
        line.parts.every(
          (it) => !it.contains(_twoLetters) || names.contains(it),
        );
  }

  /// "ANNULATION PAIN -1,20" under "PAIN 1,20".
  bool _isVoid(_Line line) =>
      line.kind == _Kind.item &&
      (line.parts.firstOrNull?.startsWith('ANNUL') ?? false) &&
      (line.amount?.isNegative ?? false) &&
      lines
          .takeWhile((it) => it != line && it.kind != _Kind.total)
          .any((it) => it.kind == _Kind.item && it.amount == -line.amount!);

  static final _twoLetters = RegExp('[A-Z]{2}');

  /// The figures of a card that are hidden are no word.
  static bool _isWord(String part) =>
      part.length >= 3 &&
      !part.contains(RegExp('[0-9%]')) &&
      !RegExp(r'^X+$').hasMatch(part);

  /// A figure in a word is a letter that was misread: "AC0MPTE".
  static String _asRead(String part) =>
      _digit.allMatches(part).length == 1 && part.length >= 5
      ? part.replaceAllMapped(_digit, (it) => _letterOf[it[0]] ?? it[0]!)
      : part;
  static final _digit = RegExp('[0-9]');
  static const _letterOf = {
    '0': 'O', '1': 'I', '3': 'E', '4': 'A', '5': 'S', '8': 'B', //
  };

  /// Whether the line holds one of [some], as far as signs that look alike can
  /// tell: "DEVlS".
  static bool _seemsToHold(_Line line, Set<String> some) {
    String alike(String word) => _asRead(word).replaceAll('L', 'I');
    final words = some.map(alike).toSet();
    return line.parts.map(alike).any(words.contains);
  }

  /// "REGLEMENT CPAM", "CHEQUE ASSURANCE": who paid is not the user.
  static bool _isKnownWay(String label) =>
      _Line._partsOf(foldName(label).toUpperCase())
          .map(_asRead)
          .every((it) => !_isWord(it) || _startsWith(it, _ways));

  static final List<String> _ways = {
    for (final way in paymentWords) ...way.split(' '),
    ...paidPartWords,
    ...changeWords,
    ...knownWays,
  }.toList();

  /// Nothing under the total says that more, or less, was paid: a tip, a price
  /// after a discount, a way to pay in words that are not known here.
  bool _hasNoMore(_Candidate one) {
    final printed = one.amount;
    final off = _sum([
      for (final it in _items(one.at))
        if (it.amount.isNegative) it.amount,
    ]);
    bool isTold(Money amount) =>
        amount.isZero ||
        amount == printed ||
        // The discounts, told again.
        amount == off ||
        amount == -off ||
        // The price without tax.
        _taxes.any((tax) => amount + tax == printed) ||
        // One of the payments: the slip of a card.
        (one.paid ?? const []).any((it) => it.amount == amount);
    return lines.skip(one.at + 1).every((line) {
      if (line.kind == _Kind.payment && line.amount != null ||
          line.kind == _Kind.stamp ||
          line.kind == _Kind.total ||
          line.isDetail ||
          line.tax != null ||
          _isTaxRow(line, printed)) {
        return true;
      }
      // "POURBOIRE 5"
      if (line.holds(tipWords) && line.amounts.isEmpty) {
        return !line.text.contains(RegExp('[1-9]'));
      }
      final isNews =
          _isPartly(line) ||
          line.holds(besideTotal) ||
          line.holds(const {'SOLDE'}) && line.holds(accountWords) ||
          // Whether a reward was won or used is told by what was paid, and so
          // is the part that meal vouchers paid.
          one.paid != null &&
              (line.holds(saysNothing) ||
                  line.holds(const {'PAIEMENTS'}) && line.holds(const {'TR'}));
      return _allIn(line).every(
        (it) =>
            isTold(it) ||
            !it.isNegative && (isNews || _isShare(line, it, of: printed)),
      );
    });
  }

  /// "TillSoft version Store-Pos :8.27Z": the program of the till. Its number
  /// has a point and no currency, and stands right after the word or a colon.
  /// Nothing else in that line is its, and where a tip is named it may be that.
  static bool _isVersion(_Line line, _Printed one) {
    final match = _version.firstMatch(line.text);
    return match != null && one.start == match.end && !line.holds(tipWords);
  }

  static final _version = RegExp(
    r'\bversion\b(?:\W*|[^\d:]*:\s?)(?=\d+\.\d+(?!\d|\s?(?:€|EUR|DT|TND)))',
    caseSensitive: false,
  );

  /// "1 5,00 1,00 6,00": the price without tax, the tax and the price, under a
  /// head that names them.
  static bool _isTaxRow(_Line line, Money printed) {
    final some = [for (final one in line.amounts) one.amount];
    if (some.length != 3 ||
        line.parts.any((it) => _letters.hasMatch(it) && it != 'BRUT')) {
      return false;
    }
    some.sort((a, b) => a.compareTo(b));
    final [low, mid, high] = some;
    return !low.isNegative && low + mid == high && high <= printed;
  }

  /// "SOIT PAR PERSONNE 22,50". What each pays for something is no share.
  static bool _isShare(_Line line, Money part, {required Money of}) {
    if (!line.holds(const {'PAR'}) ||
        !line.holds(const {'PERS', 'PERSONNE'}) ||
        line.parts.any((it) => _isWord(it) && !shareWords.contains(it))) {
      return false;
    }
    final (one, all) = (part.minor, of.minor);
    for (var many = 2; many <= _table; many++) {
      final gap = one * many - all; // one currency: of one paper
      if (gap.abs() < many) return true;
    }
    return false;
  }

  static const _table = 50; // not money: guests

  /// Every amount of a line, wherever it stands: "50 €" too.
  Iterable<Money> _allIn(_Line line) => [
    for (final one in line.amounts)
      if (!_isVersion(line, one) &&
          !_perUnit.hasMatch(line.text.substring(one.end)) &&
          !_measure.hasMatch(line.text.substring(one.end)))
        one.amount,
    for (final match in _round.allMatches(line.text))
      Money(
        int.parse((match[1] ?? match[2])!) * _tens(currency.storageExponent),
        currency,
      ),
  ];

  static final _measure = RegExp(
    r'^\s?(?:L|LITRES?|KG|G|KM|%)(?![\p{L}])',
    caseSensitive: false,
    unicode: true,
  );
  static final _round = RegExp(
    r'(?<![\d.,/-])(\d{1,6})\s?(?:€|EUR(?:OS?)?\b|DT\b|TND\b)'
    r'|(?:€|\bEUR)\s?(\d{1,6})(?![\d.,/-])',
    caseSensitive: false,
  );

  /// Money that was given back is no purchase: the user has to look at it.
  /// "Remboursement sous 30 jours", under the total, is a rule of the shop.
  late final bool _givesBack = () {
    final first = lines.indexWhere(
      (it) =>
          it.kind == _Kind.total || it.kind == _Kind.item && it.amount != null,
    );
    // Under what was paid stand the rules of the shop.
    final paid = lines.indexWhere(
      (it) => it.kind == _Kind.payment && it.amount != null,
    );
    final total = lines.indexWhere((it) => it.kind == _Kind.total);
    return lines.indexed.any((it) {
      final (at, line) = it;
      bool begins(List<String> some) =>
          line.parts.any((it) => some.any(it.startsWith));
      return at < first &&
              (_seemsToHold(line, noPurchase) ||
                  noPurchasePairs.any(
                    (it) => line.holds({it.$1}) && line.holds({it.$2}),
                  ) ||
                  begins(const ['RETOUR']) && !line.holds(notRefunds)) ||
          at <= first &&
              line.holds(const {'RETRAIT'}) &&
              !line.holds(const {'MAGASIN'}) ||
          line.holds(const {'RETRAIT'}) && line.holds(const {'ESPECES'}) ||
          _seemsToHold(line, refusedWords) ||
          line.holds(const {'NON'}) && line.holds(grantedWords) ||
          begins(const ['RETOUR']) &&
              line.holds(goods) &&
              !line.holds(ruleWords) ||
          at < total &&
              line.kind == _Kind.item &&
              line.parts.skip(1).any(_isGivenBack) ||
          line.words == 'CREDIT' ||
          begins(const ['ANNUL']) &&
              !begins(const ['ANNULABLE']) &&
              (at < first || line.parts.length <= 3) &&
              !_isVoid(line) ||
          begins(const ['AVOIR']) &&
              (at < first || line.amount != null) &&
              !line.holds(notRefunds) ||
          line.holds(const {'TRANSACTION'}) && line.holds(const {'CREDIT'}) ||
          begins(const ['REMB']) &&
              !line.holds(const {'NON', 'NI'}) &&
              (line.amount != null ||
                  at <= total ||
                  !line.holds(const {'JOURS'}) && (paid < 0 || at <= paid));
    });
  }();

  /// "JEAN RENDU"
  static bool _isGivenBack(String part) =>
      part != 'RETOUR' && changeWords.contains(part);

  /// Each tax that was printed, and all of them together.
  late final Set<Money> _taxes = () {
    final rows = [
      for (final line in lines)
        ?(line.tax?.tax ?? (line.holds(const {'TVA'}) ? line.amount : null)),
    ];
    return {...rows, _sum(rows)};
  }();

  /// Looks for what proves [printed], and for what denies it.
  _Candidate _weigh(int at, Money printed, {required bool isAmbiguous}) {
    final above = _stamp(lines.take(at));
    final under = _stamp(lines.skip(at));
    final items = _items(at);
    final bought = _bought(at) + (above ?? Money.zero(currency));
    // A stamp under the total is paid with it, or only told again.
    final withStamp = under == null ? null : printed + under;
    var amount = printed;
    var paid = _paymentsOf(at, printed);
    if (paid == null && withStamp != null) {
      paid = _paymentsOf(at, withStamp);
      if (paid != null) amount = withStamp;
    }
    final isBought =
        items.isNotEmpty &&
        (bought == printed || under != null && bought + under == printed);
    final isRest = lines[at].holds(const {'RESTE'}) && !lines[at].isPrice;
    final isTold = under == null || paid != null || bought + under == printed;
    final proofs = [
      if (isBought) 1,
      // What was left to pay is no price, though it was paid.
      if (paid != null && !isRest) 1,
      if (_taxed.contains(printed)) 1,
    ].length;
    // One payment alone is not enough when more was bought, or when the taxes
    // make another price.
    final isDoubted =
        proofs == 1 &&
        (paid != null && bought > amount ||
            _taxed.isNotEmpty && !_taxed.contains(printed));
    return (
      at: at,
      amount: amount,
      isAmbiguous: isAmbiguous,
      isBought: isBought,
      paid: paid,
      proofs: proofs,
      isDenied:
          isRest ||
          !isTold ||
          isDoubted ||
          paid == null && _isPaidOtherwise(at),
    );
  }

  /// The payments under the total that add up to [sum]: all of them, or those
  /// before the slips, each of which begins with a total of its own and tells
  /// one of them again; or the same one printed twice.
  List<ReceiptPayment>? _paymentsOf(int at, Money sum) {
    final paid = <ReceiptPayment>[];
    List<ReceiptPayment>? found;
    for (final (index, line) in lines.indexed.skip(at + 1)) {
      if (line.kind == _Kind.payment) {
        final one = _paid[index];
        // A payment that was not read: nothing is known of their sum.
        if (one == null && _cutAmount.hasMatch(line.text)) return null;
        if (one != null) paid.add(one);
        // "CB 15,49 / CB 15,49": from here on they are told again.
        if (found == null && _sumOf(paid) == sum) found = [...paid];
      }
    }
    if (paid.isEmpty) return null;
    if (_sumOf(paid) == sum) return paid;
    if (found == null) return null;
    final amounts = {for (final it in found) it.amount};
    return paid.every((it) => amounts.contains(it.amount)) ? found : null;
  }

  Money _sumOf(List<ReceiptPayment> some) =>
      _sum([for (final it in some) it.amount]);

  /// All that was paid could be read, and it is another sum.
  bool _isPaidOtherwise(int at) {
    final under = lines.skip(at).where((it) => it.kind == _Kind.payment);
    return under.any((it) => it.amount != null) &&
        under.every((it) => it.amount != null || !_cutAmount.hasMatch(it.text));
  }

  late final Set<Money> _taxed = _pricesOfTaxes();

  /// The prices that the taxes make: the sum of the rows of their table, and
  /// the price without tax with the taxes added.
  Set<Money> _pricesOfTaxes() {
    final rows = [for (final line in lines) ?line.tax];
    if (rows.isEmpty) return <Money>{};
    final gross = [for (final row in rows) ?row.gross];
    final net = {
      for (final line in lines)
        if (_startsWith(line.words, const ['TOTAL', 'HT']) &&
            line.holds(const {'HT', 'NET'}))
          ?line.amount,
    };
    final prices = {
      if (gross.length == rows.length) _sum(gross),
      if (net.length == 1) net.single + _sum([for (final row in rows) row.tax]),
    };
    final stamp = _stamp(lines);
    return {
      ...prices,
      if (stamp != null)
        for (final price in prices) price + stamp,
    };
  }

  /// In the line of the total, or alone in the next one.
  ({Money amount, bool isAmbiguous})? _amountOfTotal(int at) {
    final line = lines[at];
    if (line.amount case final amount?) {
      return (amount: amount, isAmbiguous: false);
    }
    final text = _withoutCount(line.text);
    if (text.contains(RegExp(r'\d'))) {
      // "TOTAL 279" where every price has its cents: a mark was not read.
      if (currency.storageExponent > 0 &&
          !text.contains(RegExp(r'\d\s?[.,]\s?\d')) &&
          lines.any((it) => it.amounts.isNotEmpty)) {
        return null;
      }
      // "TOTAL 12,500" in euros.
      final parsed = parseAmount(
        text,
        country: country,
        accountCurrency: currency,
      );
      return parsed == null || parsed.money.currency.code != currency.code
          ? null
          : (amount: parsed.money, isAmbiguous: parsed.isAmbiguous);
    }
    final next = lines.elementAtOrNull(at + 1);
    return next?.kind == _Kind.other &&
            next?.amount != null &&
            _letters.allMatches(_labelOf(next!)).length < 2
        ? (amount: next.amount!, isAmbiguous: false)
        : null;
  }

  /// Rule 5.
  _Total _withoutTotal() {
    // The word may have been read, and its amount not.
    final word = lines.indexWhere((it) => it.kind == _Kind.total);
    final end = word < 0 || _items(word).isEmpty ? lines.length : word;
    final sum =
        _bought(end) + (_stamp(lines.take(end)) ?? Money.zero(currency));
    final isFound =
        !sum.isZero &&
        lines.any(
          (line) =>
              (line.kind == _Kind.other || line.kind == _Kind.payment) &&
              line.amount == sum,
        );
    return (
      total: isFound ? sum : null,
      proof: isFound ? TotalProof.doubtful : TotalProof.none,
      end: end,
      isAmbiguous: false,
      payments: _allPayments,
    );
  }

  static const _percent = 100; // not money: basis points in one %
  static const int _whole = 100 * _percent; // not money: 100 %
  static final _rate = RegExp(r'(?<![\d.,])(\d{1,2})(?:[.,](\d{1,2}))?\s?%');

  /// "TVA 20,00% 0,36", or a row of the table: a rate and two or three of the
  /// tax, the price without it and the price with it, in any order.
  _Tax? _taxOf(_Line line) {
    final match = _rate.firstMatch(line.text);
    if (match == null) return _bareTaxOf(line);
    if (_isDiscount(line)) return null;
    final rate = _rateOf(match);
    final amounts = [for (final one in line.amounts) one.amount]..sort();
    if (amounts.firstOrNull?.isNegative ?? true) return null;
    _Tax row(Money tax, Money? gross) => (rateBp: rate, tax: tax, gross: gross);
    if (amounts case [final tax, final net, final gross]
        when tax + net == gross) {
      return row(tax, gross);
    }
    final isTax = line.holds(const {'TVA', 'VAT'});
    // Without a column of its own, the rate tells which two they are, to the
    // smallest unit. Something bought has a name, and no such row.
    final before = line.text.substring(0, match.start);
    if (isTax || _letters.allMatches(before).length <= 2) {
      if (amounts case [final less, final more]) {
        bool makes(Money net, Money tax) => _makes(rate, net: net, tax: tax);
        if (makes(less, more - less)) return row(more - less, more);
        if (makes(more - less, less)) return row(less, more);
        if (makes(more, less)) return row(less, less + more);
      }
    }
    return isTax && amounts.length < 3 ? row(amounts.first, null) : null;
  }

  static int _rateOf(RegExpMatch match) =>
      int.parse(match[1]!) * _percent +
      int.parse((match[2] ?? '').padRight(2, '0'));

  /// The [tax] is the one that the rate gives, to the smallest unit: once, or
  /// for each of the things bought when each was [rounded] by itself.
  static bool _makes(
    int rate, {
    required Money net,
    required Money tax,
    int rounded = 1,
  }) {
    final made = net.minor * rate;
    final told = tax.minor * _whole;
    return (made - told).abs() <= _whole * rounded; // one currency: one row
  }

  /// "5,50 0,52 9,42 9,94": the sign stands in the head of the table. The three
  /// amounts have to be those that the rate gives.
  _Tax? _bareTaxOf(_Line line) {
    final match = _bareRate.firstMatch(line.text);
    if (match == null || _letters.hasMatch(line.text)) return null;
    final amounts = [
      for (final one in line.amounts)
        if (one.start >= match.end) one.amount,
    ]..sort();
    final rate = _rateOf(match);
    final bought = lines
        .takeWhile((it) => !identical(it, line))
        .where((it) => it.kind == _Kind.item && it.amount != null)
        .length;
    return switch (amounts) {
      [final tax, final net, final gross]
          when !tax.isNegative &&
              tax + net == gross &&
              _makes(rate, net: net, tax: tax, rounded: bought + 1) =>
        (rateBp: rate, tax: tax, gross: gross),
      _ => null,
    };
  }

  static final _bareRate = RegExp(r'^(\d{1,2})[.,](\d{1,2})\s+(?=\d)');

  Day? _day(Day today) {
    for (final line in lines) {
      for (final match in _date.allMatches(_inFigures(line.words))) {
        final (first, middle, last) = (match[1]!, match[3]!, match[4]!);
        final isYearFirst = first.length == 4;
        if (isYearFirst ? last.length != 2 : last.length == 3) continue;
        // "t4/12/2026": a figure was read as a letter, and the day is another.
        // "O4" is 04, and "Le4" the 4th, but "Lel4" may be the 14th. "Lundi"
        // ends with a letter of its own.
        if (first.length == 1 &&
            _letterBefore.hasMatch(match.input.substring(0, match.start))) {
          continue;
        }
        final year = isYearFirst ? first : last;
        final day = _dayOf(
          int.parse(year.length == 2 ? '20$year' : year),
          int.parse(middle),
          int.parse(isYearFirst ? last : first),
        );
        if (day == null || day > today) continue;
        if (Day(day.year + 2, day.month, day.day) < today) continue;
        return day;
      }
    }
    return null;
  }

  static final _letterBefore = RegExp(
    r'(?:(?<![A-Z])[A-NP-Z]|[A-Z]O|(?<!D)I|[L|])$',
  );

  /// Whether [text] begins with a day of one figure: "4/12/2026".
  static bool beginsWithOneFigure(String text) =>
      _date
          .matchAsPrefix(_inFigures(foldName(text).toUpperCase()))?[1]
          ?.length ==
      1;

  /// "31/DEC/26", "31 DECEMBRE 2026".
  static String _inFigures(String words) => words.replaceAllMapped(
    RegExp(r'(\d{1,2})[ ./-]?([A-Z]{3,9})\.?[ ./-]?(\d{4}|\d{2})(?!\d)'),
    (it) {
      final month = monthWords.indexWhere((of) => of.contains(it[2]));
      return month < 0 ? it[0]! : '${it[1]}/${month + 1}/${it[3]}';
    },
  );

  static final _date = RegExp(
    r'(?<![\d./-])(\d{4}|\d{1,2})([./-])(\d{1,2})\2(\d{4}|\d{2})(?![\d/-]|\.\d|,\d{2,3}(?![\d:]))',
  );

  static Day? _dayOf(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1) return null;
    final read = Day(year, month, day);
    return read.month == month && read.day == day ? read : null;
  }

  /// Its name is at the top, or it is a drawing that no reader reads: then it
  /// is looked for everywhere but among the things bought.
  String? _payee(PayeeFinder payees) {
    for (final line in lines.take(_head)) {
      if (payees.payeeOf(line.text) case final payee?) return payee;
    }
    final others = {
      for (final line in lines.skip(_head))
        if (line.amount == null || line.kind == _Kind.other)
          ?payees.payeeOf(line.text),
    };
    return others.length == 1 ? others.single : null;
  }

  static const _head = 6;

  /// A reader makes words of the scripts that it reads badly.
  static final _latin = RegExp('[A-Z]');
  static final _numbers = RegExp(r'\d.*\d.*\d');

  /// Rule 9: a well known shop, two things that say the same, or else the one
  /// that looks like a name.
  String? _shopSaid() {
    final head = lines
        .take(_head)
        .takeWhile((line) => !_slipDay.hasMatch(line.words))
        .toList();
    if (_wellKnown(head) case final name?) return name;
    final slip = _merchant();
    final towns = {
      for (final line in lines)
        if (_town.hasMatch(line.text)) _lettersOf(line.words),
    };
    final company = head
        .where(_isOfCompany)
        .map((line) => withoutForm(line.text))
        .where(looksLikeName)
        .firstOrNull;
    final read = _shop();
    final top = read == null ? null : cleanShop(read);
    final isTop =
        top != null &&
        looksLikeName(top) &&
        !towns.contains(_lettersOf(foldName(top).toUpperCase()));
    final others = [?company, if (slip != null) cleanShop(slip.name)];
    // The same name twice: the company, in plain letters, is read best.
    if (top != null && company != null && isSameShop(top, company)) {
      return isTop && company.contains(top) ? top : company;
    }
    if (isTop) return top;
    return others.where(looksLikeName).firstOrNull ??
        (_sites.length == 1 ? _sites.single : null);
  }

  String? _wellKnown(List<_Line> head) {
    bool isPlace(_Line line) =>
        line.holds(streetWords) || _town.hasMatch(line.text);
    final top = head.takeWhile((line) => line.amount == null).toList();
    final atTop = [
      for (final line in top)
        if (!isPlace(line))
          ?bigShopIn(line.text, isHead: true) ?? wordShopIn(line.text),
    ];
    if (atTop.isNotEmpty) return atTop.first;
    final said = [
      for (final site in _sites) ?bigShopAt(site),
      for (final line in lines.skip(top.length))
        if (line.amount == null && !isPlace(line) && !_isPayment(line))
          ?bigShopIn(line.text, isHead: false),
    ];
    return said.toSet().length == 1 ? said.first : null;
  }

  late final Set<String> _sites = {
    for (final line in lines)
      for (final it in _site.allMatches(line.text)) it[1]!.toLowerCase(),
  };

  /// Just above the address: over it a drawing may have been read as words.
  String? _shop() {
    // On a short receipt the slip is not far.
    final head = lines
        .take(_head)
        .takeWhile((line) => !_slipDay.hasMatch(line.words))
        .toList();
    final slip = _merchant();
    final address = head.indexWhere(
      (line) => line.holds(streetWords) || _town.hasMatch(line.text),
    );
    final towns = {
      for (final line in head)
        if (_town.hasMatch(line.text)) _lettersOf(line.words),
    };
    bool isTown(_Line line) =>
        towns.contains(line.words) ||
        // The shop has another name on the slip of the card, and is there.
        slip != null &&
            slip.words != line.words &&
            ('${slip.town} '.startsWith('${_lettersOf(line.words)} ') ||
                // The figures before it may have been read as letters.
                !slip.isTownRead &&
                    slip.words.endsWith(' ${line.words}') &&
                    slip.town.endsWith(line.words));
    final all = [
      for (final line in head)
        if (_latin.allMatches(line.words).length >= 3 &&
            line.amount == null &&
            line.kind != _Kind.total &&
            !line.holds(neverShops) &&
            !_whoServed.hasMatch(line.words) &&
            !line.holds(streetWords) &&
            !isTown(line) &&
            !_site.hasMatch(line.text) &&
            !_hours.hasMatch(line.words) &&
            !_sentence.hasMatch(line.text) &&
            _isName(line) &&
            !_numbers.hasMatch(_withoutNumber(line.text)))
          line,
    ];
    // The company that keeps the shop, unless it has no other name.
    final shops = all.where((line) => !_isOfCompany(line)).toList();
    final own = shops.where((line) => !isBesideAnother(line.text)).toList();
    final names = own.isNotEmpty ? own : (shops.isEmpty ? all : shops);
    final above = address < 0
        ? const <_Line>[]
        : names.where((line) => head.indexOf(line) < address);
    final name = (above.lastOrNull ?? names.firstOrNull)?.text;
    if (name != null) return _withoutNumber(name);
    if (slip != null) {
      // "BELMARCHE LYON", under a head that only says "LYON".
      final town = head
          .where(isTown)
          .map((line) => ' ${line.words}')
          .where(slip.words.endsWith)
          .firstOrNull;
      return slip.name
          .substring(0, slip.name.length - (town?.length ?? 0))
          .trim();
    }
    return _sites.length == 1 ? _sites.single : null;
  }

  /// What only the head of a receipt holds.
  static bool _isHead(_Line line) =>
      _isAtTill(line) ||
      line.holds(neverShops) ||
      line.holds(streetWords) ||
      _isOfCompany(line) ||
      _town.hasMatch(line.text) ||
      _site.hasMatch(line.text) ||
      _hours.hasMatch(line.words) ||
      _sentence.hasMatch(line.text) ||
      _date.hasMatch(line.words);

  /// "Client 123456", "Caisse 024".
  static bool _isAtTill(_Line line) =>
      line.holds(headWords) || _whoServed.hasMatch(line.words);

  /// "SARL DUPONT", "DUPONT S.A.R.L."
  static bool _isOfCompany(_Line line) =>
      line.holds(companyWords) || _dottedForm.hasMatch(line.words);
  static final _dottedForm = RegExp(
    r'(?<![^\s])(?:S\.A\.(?:R\.L|S\.U|S)?|E\.U\.R\.L|S\.N\.C|S\.U\.A\.R\.L)'
    r'\.?(?!\S)',
  );

  /// Who served, and who bought. "AU CLIENT ROI" is a shop.
  static final _whoServed = RegExp(
    r'^(?:(?:VOTRE|VOS|NOTRE|NO?|NUMERO)\b[^A-Z]*)?'
    r'(?:VENDEU(?:R|SE)|HOTESSE|CAISSE|CAISSIERE?|CONSEILLERE?|CLIENTE?)\b',
  );

  /// "Ouvert de 9h à 21h". A shop may be called "EPICERIE 24H".
  static final _hours = RegExp(
    r'\b\d{1,2} ?H(?:\d{2})?\b.*\b\d{1,2} ?H(?:\d{2})?\b|'
    r'^OUVERT\b.*\d|^DU LUNDI',
  );

  /// Good words of the shop, not its name: "Le bon prix chaque jour."
  /// "S.A.R.L." and "& Cie." end a name.
  static final _sentence = RegExp(
    r'\S+\s+\S+\s+\S.*(?:[!?…]|(?<!\.\p{L}|\s(?:cie|ltd|ste|ets))\.)$',
    unicode: true,
    caseSensitive: false,
  );

  static String _lettersOf(String words) =>
      words.replaceAll(RegExp('[^A-Z ]'), ' ').replaceAll(_spaces, ' ').trim();

  /// "MARTEAU BLEU 013": the number of the shop.
  static String _withoutNumber(String text) =>
      text.replaceFirst(RegExp(r'\s+\d{3,4}$'), '');

  /// On the slip of a card the name follows the day and the hour, and the town
  /// follows the name.
  ({String name, String words, String town, bool isTownRead})? _merchant() {
    final at = lines.indexWhere((line) => _slipDay.hasMatch(line.words));
    if (at < 0 || at + 1 >= lines.length) return null;
    final line = lines[at + 1];
    final below = lines.elementAtOrNull(at + 2);
    return _latin.allMatches(line.words).length < 3 ||
            line.amount != null ||
            _numbers.hasMatch(line.text) ||
            _neverInName.hasMatch(line.text)
        ? null
        : (
            name: line.text,
            words: line.words,
            town: _lettersOf(below?.words ?? ''),
            isTownRead: below != null && _town.hasMatch(below.text),
          );
  }

  static final _slipDay = RegExp(
    r'^LE \d{2}[/.]\d{2}[/.]\d{2,4} A \d{1,2}[:H]\d{2}',
  );

  /// A drawing makes bits of words, and signs that no name has.
  static bool _isName(_Line line) =>
      !_neverInName.hasMatch(line.text) &&
      (!line.words.trim().contains(' ') || _longWord.hasMatch(line.words));
  static final _neverInName = RegExp(r'[\\|<>{}\[\]()~$=_]');
  static final _longWord = RegExp('[A-Z]{4}');

  /// "34000 SETE", "SETE 34000".
  static final _town = RegExp(
    r'^(?:F-?)?\d{4,5}\s+\p{L}{2}|^[\p{L} -]{2,}\s\d{5}$',
    unicode: true,
  );

  /// The name is often a drawing, and the web address is not.
  static final _site = RegExp(
    r'(?<![\w@.-])(?:www\.)?([a-z0-9-]{3,40})\.(?:fr|tn|com|net|eu)(?![\w.-]*\w)',
    caseSensitive: false,
  );
}
