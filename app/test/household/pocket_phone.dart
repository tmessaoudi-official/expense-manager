import 'package:store/store.dart';

/// What one reminder is about, whatever row it has.
typedef Told = ({String kind, String of, String about, DateTime at});

String subjectOf(ReminderSubject subject) => switch (subject) {
  AboutSeries(:final of) => of.id,
  AboutLimit(:final line) => [
    line.key.categoryId, line.key.currency.code, line.key.span.name, //
  ].join(' '),
  AboutShortfall(:final currency) => currency.code,
  AboutLastDay(:final of) => of.account.id!,
  AboutCardUse(:final of) => of.account.id!,
  AboutLunarYear() => 'zakat',
  AboutAccountsToCheck() => 'accounts',
};

/// The alarms and the tray of a phone. It rings by itself, and forgets its
/// alarms when it restarts.
final class PocketPhone {
  final _waiting = <String, HandedReminder>{};
  final _tray = <String>{};

  /// All that rang, in order.
  final List<Told> rang = [];

  static Told told(HandedReminder one) => (
    kind: one.kind.name,
    of: subjectOf(one.of),
    about: '${one.about}',
    at: one.at.toUtc(),
  );

  PhoneTells get tells => (waiting: {..._waiting.keys}, shown: {..._tray});

  List<Told> get waiting => [for (final one in _waiting.values) told(one)];

  void take(HandedOver handed) {
    _waiting
      ..clear()
      ..addEntries([for (final one in handed.waiting) MapEntry(one.id, one)]);
    _tray.removeAll(handed.over);
  }

  void ringUntil(DateTime now) {
    final due = [
      for (final one in _waiting.values)
        if (!one.at.isAfter(now)) one,
    ]..sort((a, b) => a.at.compareTo(b.at));
    for (final one in due) {
      _waiting.remove(one.id);
      _tray.add(one.id);
      rang.add(told(one));
    }
  }

  void restart() {
    _waiting.clear();
    _tray.clear();
  }

  void clearTray() => _tray.clear();

  /// What no phone should do.
  void lose() => _waiting.clear();
}
