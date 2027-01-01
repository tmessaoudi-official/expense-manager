/// [row] is in an event that is there (`LED-021`). One that was deleted keeps
/// its expenses, for the undo, and holds none of them. One of them may have
/// become a side of a transfer since: that is in none either.
String isInEvent(String row) => _inEvent(row, '');

/// [row] is in an event that is out of what is usual.
String isOfEvent(String row) => _inEvent(row, 'AND v.is_out_of_usual = 1 ');

String _inEvent(String row, String and) =>
    '($row.event_id IS NOT NULL AND $row.transfer_peer_id IS NULL '
    'AND EXISTS (SELECT 1 FROM event v WHERE v.id = $row.event_id '
    '${and}AND v.deleted_at IS NULL))';

/// [row] is no usual expense (`LED-013`): the user said so, or its event does.
String isOccasional(String row) =>
    '($row.is_occasional = 1 OR ${isOfEvent(row)})';

/// [row] was lent, borrowed or given back (`LED-020`): its one part has the
/// built-in category of what only changes pocket, and a name.
String isLoan(String row) =>
    '($row.id IN (SELECT l.transaction_id FROM transaction_split l '
    'WHERE l.category_id IN (SELECT k.id FROM category k '
    "WHERE k.system_key = 'transfer') "
    'AND l.person_id IS NOT NULL AND l.deleted_at IS NULL))';

/// [row] only corrected a balance, in another app (`ENG-043` rule 2): nobody
/// knows what it was.
String isUnexplained(String row) =>
    '($row.id IN (SELECT u.transaction_id FROM transaction_split u '
    'WHERE u.category_id IN (SELECT k.id FROM category k '
    "WHERE k.system_key = 'unexplained') AND u.deleted_at IS NULL))";

/// [row] stands beside what was earned and spent: it was lent, or it only
/// corrected a balance.
String isAside(String row) => '(${isLoan(row)} OR ${isUnexplained(row)})';

String _moved(String row, String sign) =>
    '($row.deleted_at IS NULL AND $row.transfer_peer_id IS NULL '
    "AND ($row.amount_minor $sign 0 OR $row.fx_status = 'unconverted' "
    'AND $row.original_amount_minor $sign 0) AND NOT ${isAside(row)})';

/// [row] is money that came in from outside, and is still there. One that
/// waits for a rate too: it came, and nobody knows how much it is. Not one that
/// was lent or borrowed, nor one that corrected a balance: they are no income,
/// and no expense.
String isIncoming(String row) => _moved(row, '>');

/// [row] is money that went outside, and is still there.
String isOutgoing(String row) => _moved(row, '<');
