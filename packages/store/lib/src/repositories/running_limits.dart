import 'package:engines/engines.dart';

/// One category, or a group with all that is in it, in one currency, for each
/// period or for the year (`BUD-001`, `BUD-008`).
typedef LineKey = ({String categoryId, Currency currency, LimitSpan span});

extension LineOf on LineKey {
  /// The same line of another category.
  LineKey of(String categoryId) =>
      (categoryId: categoryId, currency: currency, span: span);
}

/// What an entry does to a limit (`BUD-009`).
typedef SaidLimit = ({LineKey key, LimitEffect effect});

/// A limit that runs today, and all that is spent on it.
final class _Running {
  new(this.key, this.limits, this.cycle, this.period, this.categories);

  final LineKey key;
  final Limits limits;

  /// Null for a limit of the year.
  final Periods? cycle;
  final Period period;
  final Set<String?> categories;
  final Map<CountBasis, List<Spending>> spending = {};
  LineState? stood;
}

/// The limits that run today, with all that counts in them. It says what an
/// entry would do to them without reading the ledger again: at each key that is
/// typed, and at the moment it is saved.
final class RunningLimits {
  new({
    required Map<LineKey, Limits> limits,
    required Periods calendar,
    required Period Function(LineKey) periodOf,
    required Map<String, Set<String?>> categories,
    required this._entries,
    required this._kinds,
    required this._today,
    required this._since,
    required this._isWithoutOccasional,
  }) : _lines = [
         for (final MapEntry(:key, :value) in limits.entries)
           _Running(
             key,
             value,
             key.span == LimitSpan.year ? null : calendar,
             periodOf(key),
             categories[key.categoryId]!,
           ),
       ];

  final List<_Running> _lines;
  final List<MonthEntry> _entries;

  /// Of each category that has one: what is not sorted yet has none.
  final Map<String, CategoryKind?> _kinds;
  final Day _today;
  final Day? _since;
  final bool _isWithoutOccasional;

  /// What [payment] does to each limit it is spent from, the one that is most
  /// worth telling first. It takes the place of the entry with its identifier.
  /// [repaid] is what came back for it. The entries that came back are in it
  /// already: those [taken] with this change stand for themselves no more, and
  /// those [freed] do again. Empty when it is spent from none, and when its day
  /// is after today or in a period that is over.
  List<SaidLimit> after(
    Payment payment, {
    CameBack? repaid,
    Set<String> taken = const {},
    Iterable<Payment> freed = const [],
  }) {
    // What is lent is not spent, whatever its category. Nor is a balance that
    // was corrected.
    if (payment.isAside || payment.day > _today) return const [];
    final entry = _entryOf(payment, repaid);
    final gone = {entry.id, ...taken, for (final one in freed) one.id!};
    final now = [entry, for (final one in freed) _entryOf(one, null)];
    final said = <SaidLimit>[];
    for (final line in _lines) {
      if (!line.period.holds(payment.day)) continue;
      final its = spendingOf(
        [entry],
        categories: line.categories,
        currency: line.key.currency,
        basis: line.limits.on(line.period.first)!.basis,
      ).firstOrNull;
      if (its == null || its.amount.minor <= 0) continue;
      if (_isWithoutOccasional && its.isOccasional) continue;
      said.add((
        key: line.key,
        effect: LimitEffect(
          stood: line.stood ??= _state(line, (basis) => _read(line, basis)),
          after: _state(
            line,
            (basis) => [
              for (final one in _read(line, basis))
                if (!gone.contains(one.id)) one,
              ...spendingOf(
                now,
                categories: line.categories,
                currency: line.key.currency,
                basis: basis,
              ),
            ],
          ),
        ),
      ));
    }
    return said..sort((a, b) => byTelling(a.effect, b.effect));
  }

  List<Spending> _read(_Running line, CountBasis basis) =>
      line.spending[basis] ??= spendingOf(
        _entries,
        categories: line.categories,
        currency: line.key.currency,
        basis: basis,
      );

  LineState _state(_Running line, List<Spending> Function(CountBasis) read) =>
      stateOf(
        line.limits,
        cycle: line.cycle,
        period: line.period,
        spending: read,
        currency: line.key.currency,
        today: _today,
        since: _since,
        isWithoutOccasional: _isWithoutOccasional,
      )!;

  /// The payment as the budget will read it.
  MonthEntry _entryOf(Payment payment, CameBack? repaid) {
    final before = payment.id == null
        ? null
        : _entries.where((one) => one.id == payment.id).firstOrNull;
    final foreign = payment.foreign;
    return MonthEntry(
      id: payment.id ?? '',
      day: payment.day,
      currency: payment.amount.currency,
      parts: [
        for (final split in payment.splits)
          (
            amount: split.amount,
            kind: _kinds[split.categoryId],
            categoryId: split.categoryId,
            personId: null,
            original: split.original,
          ),
      ],
      isKnown: foreign?.status != FxStatus.unconverted,
      isEstimated: foreign?.status == FxStatus.estimated,
      // A fee has the mark of what it was taken for: the form does not know it.
      isOccasional: payment.feeOfId == null
          ? payment.isOutOfUsual
          : before?.isOccasional ?? false,
      original: foreign?.original,
      repaid: repaid == null
          ? null
          : (sum: repaid, last: null, withoutRate: const []),
    );
  }
}
