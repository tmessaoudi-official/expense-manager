import 'package:expense_manager/backup/backup_refused.dart';
import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:store/store.dart';

extension BackupWords on BuildContext {
  /// "12 décembre 2026 à 06:12", by the clock of the phone.
  String instant(DateTime at) {
    final here = at.toLocal();
    final day = DateFormat.yMMMMd(language).format(here);
    return texts.dayAndTime(
      here.day == 1 ? day.replaceFirst('1', texts.firstOfMonth) : day,
      DateFormat.Hm(language).format(here),
    );
  }

  /// "340 Ko", or "2,1 Mo" from a million bytes on.
  String fileSize(int bytes) {
    if (bytes < 1000000) return texts.kilobytes((bytes + 999) ~/ 1000);
    final tenths = (bytes + 50000) ~/ 100000;
    return texts.megabytes(NumberFormat('0.0', language).format(tenths / 10));
  }

  /// Why a backup was not opened, or not put in the place of the ledger.
  /// Nothing has changed, whatever it is.
  String backupProblem(Object error) => switch (error) {
    BackupRefused(:final problem) => switch (problem) {
      BackupProblem.notABackup => texts.backupIsNone,
      BackupProblem.newer => texts.backupIsNewer,
      BackupProblem.doesNotOpen => texts.backupStaysClosed,
      BackupProblem.damaged => texts.backupIsDamaged,
      BackupProblem.notRead => texts.backupNotRead,
      BackupProblem.tooLarge => texts.backupTooLarge,
    },
    RowsRefused(problem: LoadProblem.newer) => texts.backupIsNewer,
    RowsRefused() => texts.backupIsDamaged,
    RestoreRefused(problem: RestoreProblem.busy) => texts.restoreBusy,
    RestoreRefused(problem: RestoreProblem.noSpace) => texts.restoreNoSpace,
    BackupBlocked() => texts.backupBlocked,
    _ => texts.restoreFailed,
  };
}
