import 'package:expense_manager/backup/backup_refused.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/platform/drive_client.dart';
import 'package:expense_manager/ui/backup/backup_words.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:flutter/widgets.dart';
import 'package:store/store.dart' show RestoreRefused, RowsRefused;

extension DriveWords on BuildContext {
  String frequencyName(DriveFrequency frequency) => switch (frequency) {
    DriveFrequency.day => texts.driveDaily,
    DriveFrequency.week => texts.driveWeekly,
    DriveFrequency.month => texts.driveMonthly,
    DriveFrequency.never => texts.driveNever,
  };

  String driveNotice(DriveNotice notice) => switch (notice) {
    DriveNotice.off => texts.driveOffShort,
    DriveNotice.connect => texts.driveReconnect,
    DriveNotice.full => texts.driveFull,
    DriveNotice.refused => texts.driveRefused,
    DriveNotice.key => texts.driveKeyLost,
    DriveNotice.late => texts.driveLate,
  };

  /// What the user hears of a run they asked for.
  String driveRun(DriveRun run, DriveTrouble? trouble) => switch (run) {
    DriveRun.sent => texts.driveSent,
    DriveRun.empty || DriveRun.notDue => texts.driveEmpty,
    DriveRun.busy => texts.driveBusy,
    DriveRun.blocked => texts.backupBlocked,
    DriveRun.later => texts.driveLater,
    DriveRun.noServices => texts.driveNoServices,
    DriveRun.trouble => switch (trouble) {
      DriveTrouble.connect => texts.driveReconnect,
      DriveTrouble.full => texts.driveFull,
      DriveTrouble.key => texts.driveKeyLost,
      DriveTrouble.refused || null => texts.driveRefused,
    },
  };

  /// Why something that was asked of Drive was not done.
  String driveProblem(Object error) => switch (error) {
    DriveNotKept() => texts.driveNotKept,
    DriveRefused(:final problem) => switch (problem) {
      DriveProblem.connect => texts.driveReconnect,
      DriveProblem.full => texts.driveFull,
      DriveProblem.gone => texts.driveGone,
      DriveProblem.notABackup => texts.backupIsNone,
      DriveProblem.noServices => texts.driveNoServices,
      DriveProblem.later || DriveProblem.refused => texts.driveNoAnswer,
    },
    BackupRefused() ||
    RowsRefused() ||
    RestoreRefused() => backupProblem(error),
    // The ledger, or the phone.
    _ => texts.driveNotDone,
  };
}
