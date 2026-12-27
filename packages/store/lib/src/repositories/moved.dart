String _moved(String row, String sign) =>
    '($row.deleted_at IS NULL AND $row.transfer_peer_id IS NULL '
    "AND ($row.amount_minor $sign 0 OR $row.fx_status = 'unconverted' "
    'AND $row.original_amount_minor $sign 0))';

/// [row] is money that came in from outside, and is still there. One that
/// waits for a rate too: it came, and nobody knows how much it is.
String isIncoming(String row) => _moved(row, '>');

/// [row] is money that went outside, and is still there.
String isOutgoing(String row) => _moved(row, '<');
