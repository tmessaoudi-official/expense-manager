import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/tables/imports.dart';
import 'package:store/src/whole_json.dart';

export 'package:store/src/tables/imports.dart' show ImportFormat;

/// How the files of one bank are read, once the user said it (`ENG-015` rule
/// 2).
final class StatementProfile {
  const new({
    required this.accountId,
    required this.name,
    required this.format,
    required this.layout,
    this.encoding,
    this.delimiter,
    this.id,
  });

  /// Null until it is saved.
  final String? id;
  final String accountId;
  final String name;
  final ImportFormat format;
  final StatementLayout layout;

  /// Null when the file says it.
  final String? encoding;
  final String? delimiter;
}

/// One profile for each account and format: a bank writes them its own way.
final class ImportProfileRepository {
  const new(this._db);

  final StoreDatabase _db;

  $ImportProfileTableTable get _profiles => _db.importProfileTable;

  /// Null when no file like it came in for the account.
  Future<StatementProfile?> of(String accountId, ImportFormat format) async {
    final row = await _row(accountId, format);
    return row == null ? null : _read(row);
  }

  Future<ImportProfileRow?> _row(String accountId, ImportFormat format) =>
      (_db.select(_profiles)
            ..where(
              (row) =>
                  row.kind.equalsValue(ImportKind.statement) &
                  row.accountId.equals(accountId) &
                  row.format.equalsValue(format) &
                  row.deletedAt.isNull(),
            )
            ..orderBy([(row) => OrderingTerm(expression: row.id)])
            ..limit(1))
          .getSingleOrNull();

  /// Takes the place of the one that was there. Returns its identifier.
  Future<String> save(StatementProfile profile, Change change) =>
      _db.transaction(() async {
        final layout = profile.layout;
        if (!layout.isComplete) throw ArgumentError.value(layout, 'layout');
        final values = ImportProfileTableCompanion(
          name: Value(profile.name),
          kind: const Value(ImportKind.statement),
          accountId: Value(profile.accountId),
          format: Value(profile.format),
          encoding: Value(profile.encoding),
          delimiter: Value(profile.delimiter),
          decimalSep: Value(layout.decimalMark),
          dateFormat: Value(layout.dayOrder?.pattern),
          skipRows: Value(layout.firstRow),
          signConvention: Value(
            layout.columns.containsKey(StatementField.direction)
                ? SignConvention.directionColumn
                : layout.isInverted
                ? SignConvention.inverted
                : layout.columns.containsKey(StatementField.amount)
                ? SignConvention.signed
                : SignConvention.debitCreditColumns,
          ),
          columnMap: Value(
            jsonEncode({
              for (final MapEntry(:key, :value) in layout.columns.entries)
                key.key: value,
            }),
          ),
          typeValues: Value(switch (layout.directions) {
            (:final debit, :final credit) => jsonEncode({
              _debit: [debit],
              _credit: [credit],
            }),
            null => null,
          }),
          updatedAt: Value(change.at),
        );
        final before = await _row(profile.accountId, profile.format);
        if (before != null) {
          await (_db.update(
            _profiles,
          )..where((row) => row.id.equals(before.id))).write(values);
          return before.id;
        }
        final id = change.newId();
        await _db
            .into(_profiles)
            .insert(
              values.copyWith(
                id: Value(id),
                householdId: Value(await _db.household()),
                createdAt: Value(change.at),
              ),
            );
        return id;
      });

  static const _debit = 'debit';
  static const _credit = 'credit';

  static Directions? _directions(String? json) =>
      switch (json == null ? null : readWholeJson(json)) {
        {_debit: [final String debit], _credit: [final String credit]} => (
          debit: debit,
          credit: credit,
        ),
        _ => null,
      };

  static StatementProfile _read(ImportProfileRow row) {
    final columns = readWholeJson(row.columnMap);
    return StatementProfile(
      id: row.id,
      accountId: row.accountId!,
      name: row.name,
      format: row.format,
      encoding: row.encoding,
      delimiter: row.delimiter,
      layout: StatementLayout(
        columns: {
          for (final field in StatementField.values)
            if (columns[field.key] case final int place) field: place,
        },
        firstRow: row.skipRows,
        dayOrder: DayOrder.values
            .where((order) => order.pattern == row.dateFormat)
            .firstOrNull,
        decimalMark: row.decimalSep,
        isInverted: row.signConvention == SignConvention.inverted,
        directions: _directions(row.typeValues),
      ),
    );
  }
}
