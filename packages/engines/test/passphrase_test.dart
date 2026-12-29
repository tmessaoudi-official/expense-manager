import 'package:engines/engines.dart';
import 'package:test/test.dart';

void main() {
  for (final (typed, strength) in [
    ('', PassphraseStrength.tooShort),
    ('Sousse 2026', PassphraseStrength.tooShort),
    // Counted as they are seen, not as they are stored.
    ('🌊🌊🌊🌊🌊🌊🌊', PassphraseStrength.tooShort),
    ('aaaaaaaaaaaaaaaaaaaaaaaa', PassphraseStrength.weak),
    ('ababABABababab', PassphraseStrength.weak),
    ('abcdefghijklm', PassphraseStrength.weak),
    ('zyxwvutsrqpo', PassphraseStrength.weak),
    ('azertyuAzertyu', PassphraseStrength.weak),
    ('motdepasse motdepasse', PassphraseStrength.weak),
    ('24/12/1985 07', PassphraseStrength.weak),
    ('+216 71 234 589', PassphraseStrength.weak),
    ('Un café à Sfax', PassphraseStrength.good),
    ('بحر الزيتون الأزرق', PassphraseStrength.good),
    ('un café à Sfax, deux à Lyon', PassphraseStrength.strong),
  ]) {
    test('"$typed" is ${strength.name}', () {
      expect(strengthOf(typed), strength);
    });
  }
}
