import 'dart:io';

/// The ledgers that a restore replaced, each whole and sealed with the key of
/// this phone. They are kept until the next start of the app (`TRU-002`
/// acceptance 3).
abstract final class ReplacedLedgers {
  static const _begin = 'ledger.replaced.';
  static final _name = RegExp(r'^ledger\.replaced\.(\d+)\.db$');

  /// Until it is whole. A name of its own: one app restores once at a time.
  static const _unfinished = '${_begin}tmp';

  /// Those of this start.
  static final Set<String> _ofThisStart = {};

  /// Copies [database] beside it. Nobody writes to it meanwhile, and nothing of
  /// it waits in its log: the caller sees to that.
  static Future<File> copy(File database) async {
    final path = '${database.parent.path}/$_unfinished';
    try {
      return await database.copy(path);
    } on FileSystemException {
      await drop(File(path));
      rethrow;
    }
  }

  /// Gives a whole [copy] its name: the next one that is free.
  static Future<File> keep(File copy) async {
    final folder = _real(copy.parent);
    final last = [
      for (final file in folder.listSync())
        if (_name.firstMatch(file.uri.pathSegments.last) case final match?)
          int.parse(match[1]!),
    ].fold(0, (last, one) => one > last ? one : last);
    final kept = '${folder.path}/$_begin${last + 1}.db';
    _ofThisStart.add(kept);
    return await copy.rename(kept);
  }

  /// Whether one is kept in [folder].
  static bool isAny(Directory folder) => folder.listSync().any(
    (file) => file.uri.pathSegments.last.startsWith(_begin),
  );

  /// Deletes those of an earlier start, and what a kill left of a copy.
  static Future<void> forgetFormer(Directory folder) async {
    for (final file in _real(folder).listSync().whereType<File>().toList()) {
      if (file.uri.pathSegments.last.startsWith(_begin) &&
          !_ofThisStart.contains(file.path)) {
        await drop(file);
      }
    }
  }

  /// Without the links on the way: on some phones the folder of an app is
  /// reached through one, and SQLite tells the other end.
  static Directory _real(Directory folder) =>
      Directory(folder.resolveSymbolicLinksSync());

  /// Deletes a [copy]. One that the phone does not let go is looked for again
  /// at the next start: the ledger beside it is whole, and opens.
  static Future<void> drop(File copy) async {
    try {
      if (copy.existsSync()) await copy.delete();
    } on FileSystemException {
      return;
    }
  }
}
