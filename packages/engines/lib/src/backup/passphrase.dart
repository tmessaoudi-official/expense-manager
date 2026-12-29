/// How well a passphrase keeps a backup from whoever finds the file
/// (06-architecture.md §10.1). It is advice, but for the first one.
enum PassphraseStrength {
  /// Refused (`TRU-002` acceptance 6).
  tooShort,

  /// Long enough, and among the first that somebody would try.
  weak,

  good,

  /// Several words, or as long as that.
  strong,
}

/// The fewest characters of a passphrase.
const passphraseLength = 12;

PassphraseStrength strengthOf(String passphrase) {
  final all = passphrase.toLowerCase().runes.toList();
  if (all.length < passphraseLength) return PassphraseStrength.tooShort;
  // "aaaaaaaaaaaa", "123123123123", "abcdefghijkl", a date or a phone number.
  final isEasy =
      all.toSet().length < 6 ||
      _isRun(all) ||
      _isRepeated(all) ||
      !all.any(_isLetter);
  if (isEasy) return PassphraseStrength.weak;
  return all.length >= 20 ? PassphraseStrength.strong : PassphraseStrength.good;
}

/// Each character is the one after, or before, the one on its left.
bool _isRun(List<int> all) {
  final step = all[1] - all[0];
  if (step.abs() != 1) return false;
  for (var i = 1; i < all.length; i++) {
    if (all[i] - all[i - 1] != step) return false;
  }
  return true;
}

/// One short part, again and again: "motdepasse motdepasse " or "azertyazerty".
bool _isRepeated(List<int> all) {
  // The space after the last one is not typed.
  for (var part = 1; part * 2 <= all.length + 1; part++) {
    var isSame = true;
    for (var i = part; i < all.length && isSame; i++) {
      isSame = all[i] == all[i - part];
    }
    if (isSame) return true;
  }
  return false;
}

/// Neither a digit, nor a space or a sign as in a date. Of any alphabet.
bool _isLetter(int one) => one >= 0x61 && one <= 0x7a || one > 0x7f;
