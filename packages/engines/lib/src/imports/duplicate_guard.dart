import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:engines/src/imports/bank_label.dart';
import 'package:engines/src/imports/statement_reader.dart';
import 'package:engines/src/ledger/kinds.dart';
import 'package:engines/src/money/money.dart';
import 'package:engines/src/time/day.dart';

/// A transaction of the ledger, as far as the guard looks at it.
final class KnownEntry {
  const new({
    required this.id,
    required this.accountId,
    required this.day,
    required this.amount,
    this.names = const [],
    this.payeeId,
    this.bookedOn,
    this.importHash,
    this.isFromFile = false,
    this.externalRef,
    this.original,
    this.fxStatus = FxStatus.none,
    this.isAlone = true,
    this.isFixed = false,
    this.isDeleted = false,
  });

  final String id;
  final String accountId;
  final Day day;
  final Money amount;

  /// The name of its payee and the text it came with.
  final List<String> names;
  final String? payeeId;
  final Day? bookedOn;

  /// Set once a line of a file was seen to be this one.
  final String? importHash;

  /// A file brought it, on this account or on another.
  final bool isFromFile;
  final String? externalRef;
  final Money? original;
  final FxStatus fxStatus;

  /// Neither one side of a transfer nor a fee of something.
  final bool isAlone;

  /// Its amount cannot become another: one side of a transfer equals the other,
  /// and what a statement confirmed is a fact.
  final bool isFixed;

  /// The user deleted it. It is still known, or the next file would bring it
  /// back.
  final bool isDeleted;

  /// Whether [line] can complete it, when the user says that it is this one.
  bool canTake(StatementLine line) => !isFixed || amount == line.amount;

  /// Its amount in the account is not the bank's yet.
  bool get _isOpen =>
      fxStatus == FxStatus.estimated || fxStatus == FxStatus.unconverted;
}

/// What the guard says of one line (`ENG-006`).
sealed class LineVerdict {
  const new(this.line, this.importHash);

  final StatementLine line;

  /// To be kept with the transaction the line becomes, or completes.
  final String importHash;
}

/// Nothing in the ledger looks like it.
final class NewLine extends LineVerdict {
  const new(
    super.line,
    super.importHash, {
    this.peerId,
    this.isWithdrawal = false,
  });

  /// The other side, in another account of the user, when there is one.
  final String? peerId;

  /// It belongs in a cash account, and is no expense.
  final bool isWithdrawal;
}

/// It came in before. There is nothing to do.
final class KnownLine extends LineVerdict {
  const new(super.line, super.importHash, this.entry);

  final KnownEntry entry;
}

/// It completes [entry], which the user or a message wrote first.
final class MergeLine extends LineVerdict {
  const new(super.line, super.importHash, this.entry);

  final KnownEntry entry;
}

/// It may be one of [entries]. Only the user can say.
final class AskLine extends LineVerdict {
  const new(super.line, super.importHash, this.entries);

  final List<KnownEntry> entries;
}

/// Rule 2: the same for the same line of the same period, whatever the file.
/// [ordinal] counts, from 1, the lines of the file that are alike.
String importHashOf(StatementLine line, String accountId, int ordinal) =>
    _hash(line, accountId, cleanLabel(line.label), ordinal);

String _hash(StatementLine line, String accountId, String label, int ordinal) {
  final parts = [
    accountId,
    '${line.day}',
    '${line.amount.minor}',
    line.amount.currency.code,
    label,
    '$ordinal',
  ];
  return '${sha256.convert(utf8.encode(jsonEncode(parts)))}';
}

/// The hash of each of [lines], in their order: [importHashOf] with the lines
/// that are alike counted.
List<String> importHashesOf(List<StatementLine> lines, String accountId) {
  final counts = <(Day, Money, String), int>{};
  return [
    for (final line in lines)
      if (cleanLabel(line.label) case final label)
        _hash(
          line,
          accountId,
          label,
          counts.update(
            (line.day, line.amount, label),
            (count) => count + 1,
            ifAbsent: () => 1,
          ),
        ),
  ];
}

/// Says of each of [lines], all of the account [accountId], whether [known]
/// holds it already. Two lines never get the same entry.
///
/// [known] holds the entries of every account of the user around the days of
/// the file, without what an undone import had created: its lines may come in
/// again. What the user deleted is there, marked. [payeeOf] gives the payee a
/// text of the bank stands for. A series pays those of [paidBySeries] from this
/// account by itself: a line of one is its payment, and no transfer.
List<LineVerdict> guardLines(
  List<StatementLine> lines, {
  required String accountId,
  required List<KnownEntry> known,
  String? Function(String label)? payeeOf,
  Set<String> paidBySeries = const {},
}) {
  final guard = _Guard(accountId, known, payeeOf ?? (_) => null, paidBySeries);
  return guard.judge(lines);
}

/// Two entries that may be one transfer.
typedef TransferPair = ({KnownEntry outgoing, KnownEntry incoming});

/// How far, in days, the two sides of a transfer may be from each other.
const transferReach = 3;

/// Rule 8, for what is in the ledger already: which of [known] may be the two
/// sides of one transfer, the newest first. An entry is in one pair at most,
/// with the nearest that fits. [declined] holds the identifiers of the pairs,
/// what left and what arrived, that the user said are none.
List<TransferPair> proposeTransfers(
  List<KnownEntry> known, {
  Set<(String, String)> declined = const {},
}) {
  final came = <Money, List<KnownEntry>>{};
  final left = <KnownEntry>[];
  for (final entry in known) {
    if (!entry.isAlone || entry.isDeleted) continue;
    if (entry.amount.isNegative) {
      left.add(entry);
    } else {
      (came[entry.amount] ??= []).add(entry);
    }
  }
  int gap(TransferPair pair) =>
      pair.incoming.day.daysSince(pair.outgoing.day).abs();
  int inTime(TransferPair a, TransferPair b) =>
      switch (b.outgoing.day.daysSince(a.outgoing.day)) {
        0 => switch (b.outgoing.id.compareTo(a.outgoing.id)) {
          0 => b.incoming.id.compareTo(a.incoming.id),
          final other => other,
        },
        final days => days,
      };
  final fits = <TransferPair>[
    for (final outgoing in left)
      for (final incoming in came[-outgoing.amount] ?? const <KnownEntry>[])
        if ((outgoing: outgoing, incoming: incoming) case final pair
            when incoming.accountId != outgoing.accountId &&
                gap(pair) <= transferReach &&
                !declined.contains((outgoing.id, incoming.id)))
          pair,
  ]..sort((a, b) => gap(a) == gap(b) ? inTime(a, b) : gap(a) - gap(b));
  final taken = <String>{};
  return [
    for (final pair in fits)
      if (!taken.contains(pair.outgoing.id) &&
          !taken.contains(pair.incoming.id) &&
          taken.add(pair.outgoing.id) &&
          taken.add(pair.incoming.id))
        pair,
  ]..sort(inTime);
}

/// How far, in days, a reference of the bank still names the same payment. A
/// standing order has one reference for all its months.
const _referenceReach = 10;

/// How far, in basis points, an estimate may be from the bank's amount and
/// still be asked about. The bank adds its share, and rates move in a few days.
const _estimateTolerance = 1000; // not money: a tenth

/// How the amount of a line fits an entry.
enum _Fit {
  /// It is the same, or what was charged is, and it completes the entry.
  same,

  /// It is close: that says nothing without the shop.
  close,
}

typedef _Key = (Day, Money);

final class _Guard {
  new(
    this._accountId,
    List<KnownEntry> known,
    this._payeeOf,
    this._paidBySeries,
  ) {
    for (final entry in known) {
      if (entry.accountId != _accountId) {
        if (entry.isAlone && !entry.isDeleted) {
          _add(_elsewhere, entry.day, entry);
        }
        continue;
      }
      final hash = entry.importHash;
      if (hash != null) _byHash[hash] = entry;
      if (entry.externalRef case final ref? when ref.isNotEmpty) {
        (_byRef[ref] ??= []).add(entry);
      }
      if (entry.isDeleted) continue;
      if (hash != null) {
        _add(_seen, entry.bookedOn ?? entry.day, entry);
      } else if (entry._isOpen && entry.original != null) {
        (_estimates[entry.day] ??= []).add(entry);
      } else {
        _add(_typed, entry.day, entry);
      }
    }
  }

  final String _accountId;
  final String? Function(String label) _payeeOf;
  final Set<String> _paidBySeries;
  final _byHash = <String, KnownEntry>{};
  final _byRef = <String, List<KnownEntry>>{};

  /// By day and amount: entries no file has shown yet, those one has, and those
  /// of the other accounts.
  final _typed = <_Key, List<KnownEntry>>{};
  final _seen = <_Key, List<KnownEntry>>{};
  final _elsewhere = <_Key, List<KnownEntry>>{};

  /// By day: the ones whose amount is not the bank's yet.
  final _estimates = <Day, List<KnownEntry>>{};
  final _taken = <String>{};

  /// The references that more than one line of the file has.
  late final Set<String> _repeated;

  /// A file names the same shops again and again.
  final _words = <String, Set<String>>{};
  Set<String> _wordsOf(String text) => _words[text] ??= placeWords(text);

  static void _add(
    Map<_Key, List<KnownEntry>> entries,
    Day day,
    KnownEntry entry,
  ) => (entries[(day, entry.amount)] ??= []).add(entry);

  List<LineVerdict> judge(List<StatementLine> lines) {
    final verdicts = List<LineVerdict?>.filled(lines.length, null);
    final hashes = importHashesOf(lines, _accountId);
    final refs = <String, int>{};
    for (final line in lines) {
      if (line.reference case final ref?) refs[ref] = (refs[ref] ?? 0) + 1;
    }
    _repeated = {
      for (final MapEntry(key: ref, value: count) in refs.entries)
        if (count > 1) ref,
    };

    for (final (i, line) in lines.indexed) {
      final held = _byHash[hashes[i]];
      final entry = held ?? _withRef(line);
      if (entry == null || held == null && !_isSure(line, entry)) continue;
      if (!_taken.add(entry.id)) continue;
      verdicts[i] = entry.importHash != null || entry.isDeleted
          ? KnownLine(line, hashes[i], entry)
          : MergeLine(line, hashes[i], entry);
    }

    // An entry goes to the nearest of the lines that want it. The others are
    // looked at again without it.
    while (true) {
      final wanted = <String, int>{};
      for (final (i, line) in lines.indexed) {
        if (verdicts[i] != null) continue;
        final entry = _match(line).merge;
        if (entry == null) continue;
        final rival = wanted[entry.id];
        if (rival == null || _gap(line, entry) < _gap(lines[rival], entry)) {
          wanted[entry.id] = i;
        }
      }
      if (wanted.isEmpty) break;
      for (final MapEntry(key: id, value: i) in wanted.entries) {
        verdicts[i] = MergeLine(lines[i], hashes[i], _match(lines[i]).merge!);
        _taken.add(id);
      }
    }

    return [
      for (final (i, line) in lines.indexed)
        verdicts[i] ?? _rest(line, hashes[i]),
    ];
  }

  LineVerdict _rest(StatementLine line, String hash) {
    final entries = {..._match(line).ask, ..._renamed(line)}.toList();
    if (entries.isNotEmpty) return AskLine(line, hash, entries);
    return NewLine(
      line,
      hash,
      peerId: _peerOf(line),
      isWithdrawal: line.amount.isNegative && isWithdrawal(line.label),
    );
  }

  /// Rule 1. Some banks write one word in every line: a reference that comes
  /// back names nothing.
  KnownEntry? _withRef(StatementLine line) {
    if (_repeated.contains(line.reference)) return null;
    bool isNear(KnownEntry entry) =>
        _gap(line, entry) <= _referenceReach &&
        // Money that comes back is another payment.
        (entry.original ?? entry.amount).isNegative == line.amount.isNegative;
    final near = (_byRef[line.reference] ?? const []).where(isNear).toList();
    return near.length == 1 ? near.single : null;
  }

  /// Whether the reference they share is enough. A tip or a deposit changes the
  /// amount, and what a file showed already is there under another text.
  static bool _isSure(StatementLine line, KnownEntry entry) =>
      entry.amount == line.amount &&
      (entry.isDeleted || entry.importHash == null);

  /// Rules 3 and 4: the one entry [line] completes, or the ones to ask about.
  ({KnownEntry? merge, List<KnownEntry> ask}) _match(StatementLine line) {
    final namesake = _withRef(line);
    final isAsked =
        namesake != null &&
        !namesake.isDeleted &&
        !_taken.contains(namesake.id);
    final payee = _payeeOf(line.label);
    final words = _wordsOf(line.label);
    final named = <KnownEntry>[];
    final nameless = <KnownEntry>[];
    final others = <KnownEntry>[];
    var isSame = false; // one of the same name has the very amount
    // From 1 day before the entry to 3 days after it.
    for (var gap = -3; gap <= 1; gap++) {
      final day = line.day.addDays(gap);
      final typed = _typed[(day, line.amount)] ?? const <KnownEntry>[];
      final estimates = _estimates[day] ?? const <KnownEntry>[];
      for (final entry in typed.followedBy(estimates)) {
        if (_taken.contains(entry.id)) continue;
        final fit = _fit(line, entry);
        if (fit == null) continue;
        if (payee != null && payee == entry.payeeId ||
            entry.names.any((name) => isSamePlace(_wordsOf(name), words))) {
          named.add(entry);
          isSame |= fit == _Fit.same;
        } else if (fit != _Fit.close) {
          (entry.names.isEmpty ? nameless : others).add(entry);
        }
      }
    }
    if (isAsked) {
      return (
        merge: null,
        ask: {namesake, ...named, ...nameless, ...others}.toList(),
      );
    }
    final rivals = [...named, ...nameless];
    // The shop alone is no reason to hide one of the very amount.
    if (!isSame) return (merge: null, ask: [...rivals, ...others]);
    return rivals.length == 1
        ? (merge: named.single, ask: const [])
        : (merge: null, ask: rivals);
  }

  /// Null when it cannot be the same payment.
  _Fit? _fit(StatementLine line, KnownEntry entry) {
    final original = entry.original;
    final charged = line.original;
    if (!entry._isOpen || original == null) {
      return entry.amount == line.amount ? _Fit.same : null;
    }
    if (original.isNegative != line.amount.isNegative) return null;
    // Another currency is no charge of this purchase: "PIZZA 4 ALL".
    if (charged != null && charged.currency.code == original.currency.code) {
      return charged == original ? _Fit.same : null;
    }
    // Nobody knows what it cost.
    if (entry.fxStatus == FxStatus.unconverted) return _Fit.close;
    final gap = (line.amount - entry.amount).abs();
    return gap.minor * 10000 <= entry.amount.minor.abs() * _estimateTolerance
        ? _Fit.close
        : null;
  }

  /// Entries of an earlier file that this one does not hold under the same
  /// text, on the same day and for the same amount: some banks change the text
  /// of a line once it is booked.
  Iterable<KnownEntry> _renamed(StatementLine line) =>
      (_seen[(line.day, line.amount)] ?? const []).where(
        (entry) => !_taken.contains(entry.id),
      );

  /// Rule 8.
  String? _peerOf(StatementLine line) {
    if (_paidBySeries.contains(_payeeOf(line.label))) return null;
    KnownEntry? best;
    for (var gap = -transferReach; gap <= transferReach; gap++) {
      for (final entry
          in _elsewhere[(line.day.addDays(gap), -line.amount)] ??
              const <KnownEntry>[]) {
        if (_taken.contains(entry.id)) continue;
        if (best == null || _gap(line, entry) < _gap(line, best)) best = entry;
      }
    }
    if (best != null) _taken.add(best.id);
    return best?.id;
  }

  static int _gap(StatementLine line, KnownEntry entry) =>
      line.day.daysSince(entry.day).abs();
}
