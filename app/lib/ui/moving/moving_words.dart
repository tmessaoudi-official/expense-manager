import 'package:engines/engines.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart';

/// What the pages of the import say of the things of another app.
extension MovingWording on BuildContext {
  /// Why the file was not read.
  String movingProblem(Object error) => switch (error) {
    MovingFileRefused(:final fault) => switch (fault) {
      .other => texts.movingOther,
      .tooLarge => texts.movingTooLarge,
      .broken => texts.movingBroken,
      .tooSlow => texts.movingTooSlow,
    },
    FormerTooLarge() => texts.movingTooLarge,
    FormerNotRead() => texts.movingNotRead,
    _ => texts.movingNotRead,
  };

  /// Why nothing was brought in. Its amounts hide with the others.
  String movingFailure(Object error) => switch (error) {
    MovingUnbalanced(:final name, :final expected, :final found) =>
      texts.movingUnbalanced(name, money(found), money(expected)),
    MovingThere() => texts.movingThere,
    _ => texts.movingFailed,
  };

  String lossName(MovingLoss loss) => switch (loss) {
    .rating => texts.movingLossRating,
    .zakat => texts.movingLossZakat,
    .cover => texts.movingLossCover,
    .fee => texts.movingLossFee,
    .repayment => texts.movingLossRepayment,
    .receipt => texts.movingLossReceipt,
  };

  String leftOutName(LeftOutReason reason) => switch (reason) {
    .zero => texts.movingLeftZero,
    .toCome => texts.movingLeftToCome,
    .sameAccount => texts.movingLeftSame,
    .sideMissing => texts.movingLeftSide,
    .tooLarge => texts.movingLeftLarge,
    .unknownKind ||
    .badDay ||
    .badAmount ||
    .badAccount => texts.movingLeftUnread,
  };

  String repeatFault(RepeatFault fault) => switch (fault) {
    .unknownPace => texts.movingRepeatPace,
    .loan => texts.movingRepeatLoan,
    .unknownKind ||
    .badDay ||
    .badAmount ||
    .badAccount => texts.movingRepeatOther,
  };

  /// What an old category becomes.
  String targetName(MovingDraft draft, MovingTarget target) => switch (target) {
    ToCategory(:final id) =>
      draft.ground.categories
              .where((one) => one.id == id)
              .firstOrNull
              ?.nameIn(language) ??
          texts.noCategory,
    ToNewCategory(:final name) => texts.movingToNew(name),
    ToLoans() => texts.movingToLoans,
    ToSomeone(:final name) => texts.movingToSomeone(name),
    ToCorrection() => texts.movingToCorrection,
    ToNothing() => texts.noCategory,
    ToStart() => texts.movingToStart,
  };

  /// An old category by its own name.
  String formerCategoryName(CategoryProposal one) =>
      one.name.isEmpty ? texts.noCategory : one.fullName;

  /// What is written beside a row of the file, or the name of its category.
  String formerTitle(MovingDraft draft, FormerRow row) =>
      _titleOf(draft, [row.text, row.memo], row.categoryId);

  String repeatTitle(MovingDraft draft, FormerRepeat one) =>
      _titleOf(draft, [one.text, one.memo], one.categoryId);

  String _titleOf(MovingDraft draft, List<String> said, String? categoryId) =>
      said
          .map((one) => one.trim())
          .where((one) => one.isNotEmpty)
          .firstOrNull ??
      draft.file.ledger.categories
          .where((one) => one.id == categoryId)
          .firstOrNull
          ?.name
          .trim() ??
      texts.movingNoText;

  String formerAccountName(MovingDraft draft, String id) =>
      draft.file.ledger.accounts
          .where((one) => one.id == id)
          .firstOrNull
          ?.name
          .trim() ??
      '';

  /// What is between the user and somebody: above zero, they owe the user.
  String owedSaid(Money sum) => switch (sum) {
    Money(isZero: true) => texts.movingSettled,
    Money(isNegative: true) => texts.movingYouOwe(money(sum.abs())),
    _ => texts.movingOwesYou(money(sum)),
  };

  /// Amounts of several currencies, one after the other.
  String sums(Map<String, Money> totals) =>
      [for (final one in totals.values) money(one)].join(', ');
}
