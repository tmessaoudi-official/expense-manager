import 'dart:math';

import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// Invented receipts, damaged as a photo of a worn paper is: a figure read for
/// another, a letter lost, a line gone. A total may be missing then, or be
/// shown to be looked at. It is never called proven and wrong (`ENG-025`).
void main() {
  final euro = Currency.of('EUR');
  final nobody = PayeeFinder(const []);

  String printed(int minor) {
    final digits = '${minor.abs()}'.padLeft(3, '0');
    final at = digits.length - 2;
    return '${minor < 0 ? '-' : ''}${digits.substring(0, at)},'
        '${digits.substring(at)}';
  }

  /// [above]: how many lines stand above the total. [isSure] is false when
  /// something else was paid than what the total says.
  ({List<String> lines, int total, int above, bool isSure}) receipt(
    Random random,
  ) {
    final lines = ['CHEZ LEA', '12/03/2026'];
    var total = 0;
    for (var left = 1 + random.nextInt(8); left > 0; left--) {
      if (total > 300 && random.nextInt(8) == 0) {
        final less = 10 + random.nextInt(200);
        lines.add('REMISE ${printed(-less)}');
        total -= less;
        continue;
      }
      final name = const [
        'PAIN', 'LAIT DEMI', 'BEURRE', 'RIZ 1KG', 'EAU 6X1,5L', 'POMMES', //
      ][random.nextInt(6)];
      final (price, count) = (30 + random.nextInt(1500), 1 + random.nextInt(6));
      final sum = printed(price * count);
      lines.add(
        random.nextInt(3) == 0
            ? '$name ${printed(price)} $count $sum A T'
            : '$name $sum',
      );
      total += price * count;
    }
    if (random.nextInt(4) == 0) {
      lines.add('Total éligible TR ${printed(total ~/ 2)}');
    }
    final above = lines.length;
    lines.add(
      '${const ['TOTAL', 'A PAYER', '3 TOTAL'][random.nextInt(3)]} '
      '${printed(total)}',
    );
    final meal = total ~/ 3;
    final note = (total ~/ 1000 + 1) * 1000;
    // The price without tax, and the tax, as many receipts have them.
    final tax = (total * 2 + 6) ~/ 12;
    final table = switch (random.nextInt(4)) {
      0 => ['B 20% ${printed(total)} ${printed(tax)}'],
      1 => ['TVA 20% ${printed(tax)}', 'Total H.T. ${printed(total - tax)}'],
      _ => const <String>[],
    };
    final way = random.nextInt(8);
    lines.addAll(switch (way) {
      // What was left to pay after a meal card.
      3 => [
        'Titres Restaurant ${printed(meal)}',
        'RESTE A PAYER ${printed(total - meal)}',
        'CB ${printed(total - meal)}',
      ],
      // The slip before the line of its card.
      4 => [
        'MONTANT ${printed(meal)}',
        'Titres Restaurant ${printed(meal)}',
        'MONTANT ${printed(total - meal)}',
        'CB ${printed(total - meal)}',
      ],
      // More was paid than the total says: it is not certain.
      5 => ['POURBOIRE 2,00', 'CB ${printed(total + 200)}'],
      0 => ['CB ${printed(total)}'],
      1 => [
        'Titres Restaurant ${printed(meal)}',
        'Carte ${printed(total - meal)}',
        'MONTANT ${printed(meal)}',
        'MONTANT ${printed(total - meal)}',
      ],
      2 => ['ESPECES ${printed(note)}', 'RENDU ${printed(note - total)}'],
      _ => const [],
    });
    if (random.nextInt(4) == 0) {
      lines.add('Total Promotion ${printed(10 + random.nextInt(200))}');
    }
    lines.addAll(table);
    return (lines: lines, total: total, above: above, isSure: way != 5);
  }

  /// The higher the [level], the worse the photo.
  List<String> damaged(List<String> lines, int level, Random random) => [
    for (final line in lines)
      if (level == 0 || random.nextInt(40) >= level)
        [
          for (final sign in line.split(''))
            if (level == 0 || random.nextInt(150) >= level)
              sign
            else
              switch (random.nextInt(4)) {
                0 => '',
                1 => '${random.nextInt(10)}',
                2 => 'S',
                _ => '.',
              },
        ].join(),
  ];

  for (final (level, atLeast) in const [(0, 1650), (1, 1250), (3, 740)]) {
    test('no wrong total is certain, damage $level', () {
      var right = 0;
      for (var seed = 0; seed < 2000; seed++) {
        final random = Random(seed);
        final (:lines, :total, above: _, isSure: _) = receipt(random);
        final read = damaged(lines, level, random);
        final draft = readReceipt(
          read,
          country: 'FR',
          accountCurrency: euro,
          payees: nobody,
          today: Day(2026, 12, 31),
        );
        if (level == 0) {
          expect(draft.total?.minor, total, reason: '$seed: $read');
        }
        if (draft.proof != TotalProof.proven) continue;
        expect(draft.total?.minor, total, reason: '$seed: $read');
        right++;
      }
      expect(right, greaterThanOrEqualTo(atLeast));
    });
  }

  // A photo that nobody would keep: two misread figures may agree by chance.
  test('hardly a wrong total is certain when most is misread', () {
    var (right, wrong) = (0, 0);
    for (final level in const [8, 15]) {
      for (var seed = 0; seed < 4000; seed++) {
        final random = Random(seed);
        final (:lines, :total, above: _, isSure: _) = receipt(random);
        final draft = readReceipt(
          damaged(lines, level, random),
          country: 'FR',
          accountCurrency: euro,
          payees: nobody,
          today: Day(2026, 12, 31),
        );
        if (draft.proof != TotalProof.proven) continue;
        draft.total?.minor == total ? right++ : wrong++;
      }
    }
    expect(right, greaterThan(300));
    expect(wrong * 30, lessThan(right), reason: '$wrong of $right');
  });

  test('no word that is unknown makes a wrong total certain', () {
    final word = RegExp(r'^[\p{L} .]+', unicode: true);
    var (kept, left) = (0, 0);
    for (var seed = 0; seed < 1500; seed++) {
      final (:lines, :total, :above, :isSure) = receipt(Random(seed));
      final under = [for (var at = above; at < lines.length; at++) at];
      for (final changed in [
        ...under.map((at) => [at]),
        // All but the total, then all.
        under.skip(1).toList(),
        under,
      ]) {
        final read = [
          for (final (at, line) in lines.indexed)
            if (changed.contains(at))
              line.replaceFirst(word, 'KIWOZ ')
            else
              line,
        ];
        final draft = readReceipt(
          read,
          country: 'FR',
          accountCurrency: euro,
          payees: nobody,
          today: Day(2026, 12, 31),
        );
        if (draft.proof != TotalProof.proven) {
          left++;
          continue;
        }
        kept++;
        expect(draft.total?.minor, total, reason: '$seed: $read');
        expect(isSure, isTrue, reason: '$seed: $read');
      }
    }
    // It says so often enough for this to mean something.
    expect(kept, greaterThan(2000));
    expect(left, greaterThan(2500));
  });
}
