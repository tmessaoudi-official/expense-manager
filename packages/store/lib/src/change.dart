import 'dart:async';

import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/opening/cipher.dart';

/// Who asks for a change says when it happens and where new identifiers come
/// from. The store reads neither the clock nor a source of chance.
final class Change {
  const new({required this.at, required this.today, required this.newId});

  final DateTime at;

  /// The day it is for the user, in their time zone.
  final Day today;

  /// Gives a new UUIDv7 at each call.
  final String Function() newId;
}

extension Reading on StoreDatabase {
  /// What [read] gives, again after each change of one of [tables]. Each
  /// listener gets the present state first.
  Stream<T> watching<T>(
    Set<TableInfo<Table, Object?>> tables,
    Future<T> Function() read,
  ) => Stream.multi((out) {
    var isReading = false;
    var isStale = false;
    Timer? later;
    Future<void> refresh() async {
      isStale = true;
      if (isReading) return;
      isReading = true;
      while (isStale && !out.isClosed) {
        isStale = false;
        try {
          final value = await transaction(read);
          if (!isStale && !out.isClosed) out.add(value);
        } on StoreFailure catch (failure, trace) {
          if (failure.isBusy) {
            // The background task is writing. What is shown stays until then.
            later = Timer(const Duration(milliseconds: 500), refresh);
          } else if (!out.isClosed) {
            out.addError(failure, trace);
          }
          // Whatever happened, the listener is told.
          // ignore: avoid_catches_without_on_clauses
        } catch (error, trace) {
          if (!out.isClosed) out.addError(error, trace);
        }
      }
      isReading = false;
    }

    final changes = tableUpdates(TableUpdateQuery.onAllTables(tables))
        .listen((_) => refresh());
    out.onCancel = () async {
      later?.cancel();
      await changes.cancel();
    };
    unawaited(refresh());
  });

  /// The household everything belongs to. There is one until sharing exists.
  Future<String> household() async =>
      await householdOrNull() ??
      (throw StateError('No household yet: the first run'));

  Future<String?> householdOrNull() async {
    final query = select(householdTable)
      ..where((row) => row.deletedAt.isNull());
    return (await query.getSingleOrNull())?.id;
  }
}
