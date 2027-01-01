/// [row] was lent, borrowed or given back (`LED-020`): its one part has the
/// built-in category of what only changes pocket, and a name.
String isLoan(String row) =>
    '($row.id IN (SELECT l.transaction_id FROM transaction_split l '
    'WHERE l.category_id IN (SELECT k.id FROM category k '
    "WHERE k.system_key = 'transfer') "
    'AND l.person_id IS NOT NULL AND l.deleted_at IS NULL))';

String _moved(String row, String sign) =>
    '($row.deleted_at IS NULL AND $row.transfer_peer_id IS NULL '
    "AND ($row.amount_minor $sign 0 OR $row.fx_status = 'unconverted' "
    'AND $row.original_amount_minor $sign 0) AND NOT ${isLoan(row)})';

/// [row] is money that came in from outside, and is still there. One that
/// waits for a rate too: it came, and nobody knows how much it is. Not one that
/// was lent or borrowed: it is no income, and no expense.
String isIncoming(String row) => _moved(row, '>');

/// [row] is money that went outside, and is still there.
String isOutgoing(String row) => _moved(row, '<');
