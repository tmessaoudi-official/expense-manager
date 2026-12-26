import 'package:engines/engines.dart';
import 'package:test/test.dart';

/// ENG-005 rule 2: whose name a text of the bank is.
void main() {
  KnownAlias alias(String payee, String pattern, AliasMatch match) =>
      (payeeId: payee, pattern: pattern, match: match);
  String? of(String label, List<KnownAlias> aliases) =>
      PayeeFinder(aliases).payeeOf(label);

  // A name anywhere in the text is found.
  test('eng_005_v_1', () {
    final known = [alias('carrefour', 'CARREFOUR', AliasMatch.contains)];
    expect(of('CB CARREFOUR 1234 PARIS 12/03', known), 'carrefour');
    expect(of('CB MONOPRIX 1234 PARIS 12/03', known), isNull);
  });

  test('a whole text is known again on another day', () {
    final known = [alias('lea', 'CB CHEZ LÉA 12/03', AliasMatch.exact)];
    expect(of('CB CHEZ LEA 28/04', known), 'lea');
    expect(of('CB CHEZ LEA PARIS 28/04', known), isNull);
  });

  test('exact beats the start, which beats the middle', () {
    final any = alias('any', 'EDF GAZ PARIS', AliasMatch.contains);
    final start = alias('start', 'EDF', AliasMatch.prefix);
    final whole = alias('whole', 'EDF GAZ PARIS', AliasMatch.exact);
    expect(of('EDF GAZ PARIS', [any, start, whole]), 'whole');
    expect(of('EDF GAZ PARIS', [any, start]), 'start');
    expect(of('PRLV EDF GAZ PARIS', [any, start]), 'any');
  });

  test('among equals the longest wins, whatever the order', () {
    final short = alias('short', 'EDF', AliasMatch.contains);
    final long = alias('long', 'EDF GAZ', AliasMatch.contains);
    expect(of('PRLV EDF GAZ', [short, long]), 'long');
    expect(of('PRLV EDF GAZ', [long, short]), 'long');
    final (one, two) = (
      alias('1', 'EDF', AliasMatch.exact),
      alias('2', 'EDF', AliasMatch.exact),
    );
    expect(of('EDF', [two, one]), of('EDF', [one, two]));
  });

  test('a text without a name is nobody', () {
    final known = [alias('x', 'CB 1234', AliasMatch.exact)];
    expect(of('CB 5678', known), isNull);
    expect(of('', known), isNull);
  });
}
