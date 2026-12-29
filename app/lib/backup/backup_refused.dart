enum BackupProblem {
  /// Some other file.
  notABackup,

  /// A newer version of the app wrote it.
  newer,

  /// The passphrase is not the one, or the file changed: nobody can tell which.
  doesNotOpen,

  /// The passphrase is right, and the file is cut or changed further on.
  damaged,

  /// The phone did not give it: it is in a cloud that does not answer, or the
  /// place it is in was taken out.
  notRead,

  tooLarge,
}

/// A backup that cannot be read. Nothing was changed.
final class BackupRefused implements Exception {
  const new(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'Backup refused: ${problem.name}'; // not shown: a log
}
