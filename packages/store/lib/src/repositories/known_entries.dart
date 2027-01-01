import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/covering.dart';
import 'package:store/src/repositories/joining.dart';
import 'package:store/src/repositories/moved.dart';

/// What the guard of `ENG-006` looks at.
extension KnownEntries on StoreDatabase {
  /// The entries `t` for which [where] holds. With [asThere], one that was
  /// deleted is given as if it still were among the others.
  Future<List<KnownEntry>> knownWhere(
    String where, {
    required List<Variable> variables,
    bool asThere = false,
  }) async {
    final rows = await customSelect(
      'SELECT t.*, p.id AS named_id, p.display_name AS payee_name, '
      // What was lent, or is not explained, is no side of a move between two
      // accounts.
      '$holdsMore OR ${isAside('t')} AS is_needed, $coveredOf AS covered '
      'FROM "transaction" t '
      // What covers a part of a purchase is paid where it was made.
      'LEFT JOIN "transaction" w ON w.id = t.rest_of_id '
      'LEFT JOIN payee p ON p.id = ifnull(t.payee_id, w.payee_id) '
      // The bank shows it in the line of its purchase.
      'WHERE (t.rest_of_id IS NULL OR t.amount_minor < 0) AND $where '
      'ORDER BY t.id',
      variables: variables,
    ).get();
    return [
      for (final found in rows)
        if (transactionTable.map(found.data) case final row)
          KnownEntry(
            id: row.id,
            accountId: row.accountId,
            day: row.date,
            amount: Money(
              row.amountMinor + // one currency: that of the cover
                  found.read<int>('covered'),
              Currency.of(row.currency),
            ),
            names: [
              ?found.readNullable<String>('payee_name'),
              ?row.descriptionRaw,
            ],
            payeeId: found.readNullable<String>('named_id'),
            bookedOn: row.bookedOn,
            importHash: row.importHash,
            isFromFile: row.source == EntrySource.import,
            externalRef: row.externalRef,
            original: row.originalCurrency == null
                ? null
                : Money(
                    row.originalAmountMinor!,
                    Currency.of(row.originalCurrency!),
                  ),
            fxStatus: row.fxStatus,
            // What could be one side of a transfer, and lose nothing by it.
            isAlone:
                row.transferPeerId == null &&
                row.feeOfId == null &&
                row.fxStatus == FxStatus.none &&
                !row.isReimbursable &&
                !row.isOccasional &&
                !found.read<bool>('is_needed'),
            isFixed:
                row.transferPeerId != null ||
                row.status == EntryStatus.reconciled,
            isDeleted: !asThere && row.deletedAt != null,
          ),
    ];
  }
}
