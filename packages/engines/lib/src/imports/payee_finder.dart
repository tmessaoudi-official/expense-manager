import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/ledger/kinds.dart';

typedef KnownAlias = ({String payeeId, String pattern, AliasMatch match});

/// Finds whose name a text of the bank is (`ENG-005` rule 2).
final class PayeeFinder {
  new(Iterable<KnownAlias> aliases)
    : _aliases = [
        for (final (:payeeId, :pattern, :match) in aliases)
          // "CB 1234" is no name once it is clean: it would be everybody's.
          if (cleanLabel(pattern) case final clean when clean.isNotEmpty)
            (payeeId: payeeId, pattern: clean, match: match),
      ]..sort(_byStrength);

  /// The strongest first.
  final List<KnownAlias> _aliases;
  final _found = <String, String?>{};

  static int _byStrength(KnownAlias a, KnownAlias b) {
    final kind = a.match.index.compareTo(b.match.index);
    if (kind != 0) return kind;
    final length = b.pattern.length.compareTo(a.pattern.length);
    if (length != 0) return length;
    final text = a.pattern.compareTo(b.pattern);
    return text != 0 ? text : a.payeeId.compareTo(b.payeeId);
  }

  /// Null when nobody is known by it.
  String? payeeOf(String label) =>
      _found.putIfAbsent(cleanLabel(label), () => _find(cleanLabel(label)));

  String? _find(String text) {
    for (final (:payeeId, :pattern, :match) in _aliases) {
      final isIt = switch (match) {
        AliasMatch.exact => text == pattern,
        AliasMatch.prefix => text.startsWith(pattern),
        AliasMatch.contains => text.contains(pattern),
      };
      if (isIt) return payeeId;
    }
    return null;
  }
}
