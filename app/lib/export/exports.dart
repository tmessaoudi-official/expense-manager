import 'dart:isolate';
import 'dart:typed_data';

import 'package:engines/engines.dart';
import 'package:expense_manager/export/excel_file.dart';
import 'package:expense_manager/export/ledger_json.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/backup_files.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

enum ExportFormat {
  csv('csv'),
  excel('xlsx'),
  json('json');

  new(this.extension);

  final String extension;
}

/// A file that is ready. Only its place is missing.
typedef ExportedFile = ({String name, Uint8List bytes});

final exportsProvider = Provider<Exports>(
  (ref) => Exports(
    store: ref.watch(storeProvider),
    files: ref.watch(backupFilesProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Writes the ledger in a file that other programs read (`TRU-003`).
final class Exports {
  const new({required this._store, required this._files, required this._clock});

  final Store _store;
  final BackupFiles _files;
  final DateTime Function() _clock;

  /// What the [scope] lets through, or everything as JSON. Null when that is
  /// nothing. The categories are named as the user sees them, in [language].
  Future<ExportedFile?> make(
    ExportFormat format, {
    required String language,
    ExportScope scope = const ExportScope(),
  }) async {
    if (format == .json) {
      final rows = await _store.backup.livingRows();
      return _file(format, await Isolate.run(() => exportedJson(rows)));
    }
    final accounts = await _store.accounts.watch().first;
    final categories = await _store.categories.watch().first;
    final names = {for (final one in categories) one.id: one.nameIn(language)};
    final entries = await _store.entries.readAll(
      from: scope.from,
      to: scope.to,
    );
    final named = {
      for (final one in accounts)
        one.id!: (
          name: one.title,
          currency: one.currency,
          opening: one.isOpeningKnown ? one.opening : null,
          openingDay: one.openingDay,
        ),
    };
    final grouped = {
      for (final one in categories)
        one.id!: (name: one.nameIn(language), group: names[one.parentId]),
    };
    final bytes = await Isolate.run(() {
      final rows = exportedRows(
        scope: scope,
        entries: entries,
        accounts: named,
        categories: grouped,
      );
      if (rows.isEmpty) return null;
      return format == .csv ? exportedCsv(rows) : exportedExcel(rows);
    });
    return bytes == null ? null : _file(format, bytes);
  }

  ExportedFile _file(ExportFormat format, Uint8List bytes) =>
      (name: exportNameAt(_clock(), format), bytes: bytes);

  /// Asks where to keep the [file]. False when the user closed the dialog. The
  /// app keeps no copy.
  Future<bool> keep(ExportedFile file) => _files.save(file.name, file.bytes);
}

/// The same in each language, and in the order of the days in a list.
String exportNameAt(DateTime now, ExportFormat format) {
  String two(int number) => '$number'.padLeft(2, '0');
  final day = '${now.year}-${two(now.month)}-${two(now.day)}';
  final time = '${two(now.hour)}${two(now.minute)}';
  return 'expense-manager-$day-$time.${format.extension}';
}
