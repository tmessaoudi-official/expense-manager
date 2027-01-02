import 'package:engines/src/ledger/names.dart';
import 'package:engines/src/receipts/receipt_shop.dart';

/// A receipt that was saved before.
typedef ReceiptBefore = ({
  /// What tells its shop again.
  List<ShopKey> keys,

  /// The name that the app read on it. Null when it read none.
  String? read,

  /// What the user saved it under.
  String payeeId,
  String payee,
});

/// The payee of a shop that is known again by one of its [keys], among the
/// receipts of [before], the newest first (`ENG-025`, rule 18). Null when
/// nothing tells it.
///
/// Only what the user said counts: a name that the app read, and that nobody
/// put right, is no proof of anything. It serves when the new receipt gives no
/// name at all ([isNamed] is false).
String? shopSaidBefore(
  List<ShopKey> keys,
  List<ReceiptBefore> before, {
  required bool isNamed,
}) {
  for (final isSaid in [true, if (!isNamed) false]) {
    for (final key in keys) {
      final same = [
        for (final one in before)
          if (one.keys.contains(key) && _isSaid(one) == isSaid) one,
      ];
      if (same.isEmpty || !isSaid && !looksLikeName(same.first.payee)) continue;
      // Several shops may print the telephone of one office.
      if (key.kind == ShopKeyKind.phone &&
          same.any((one) => one.payeeId != same.first.payeeId)) {
        continue;
      }
      return same.first.payeeId;
    }
  }
  return null;
}

/// The user gave it another name than the one that was read.
bool _isSaid(ReceiptBefore one) => switch (one.read) {
  final read? => _bare(read) != _bare(one.payee),
  null => true,
};

/// Whether two names of an article, as they were [printed], are of the same
/// one: the spaces and the signs around them are of the paper.
bool isSamePrinted(String printed, String other) =>
    _bare(printed) == _bare(other);

String _bare(String name) =>
    foldName(name)
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim();
