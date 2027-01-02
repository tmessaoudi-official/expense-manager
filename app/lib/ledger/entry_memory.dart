import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/entry_form.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The day from which the app learns from what came from another app. Null when
/// it learns from all of it.
final learnsSinceProvider = Provider<Day?>(
  (ref) =>
      switch (ref.watch(settingsProvider).value?[SettingKey.importedSince]) {
        null || '' => null,
        final day => Day.parse(day),
      },
);

/// What the form remembers between two openings: what was being typed when the
/// app closed (`CAP-001` acceptance 4), and the last account and currency used.
final entryMemoryProvider = Provider<EntryMemory>(
  (ref) =>
      EntryMemory(ref.watch(storeProvider).settings, ref.watch(clockProvider)),
);

final class EntryMemory {
  const new(this._settings, this._clock);

  final SettingRepository _settings;
  final DateTime Function() _clock;

  Future<EntryForm?> draft() async => EntryForm.read(
    await _settings.read(SettingKey.draft),
    today: dayOf(_clock()),
  );

  /// Keeps what is typed so far. An empty form keeps nothing.
  Future<void> keep(EntryForm form) => _write(
    SettingKey.draft,
    form.isEmpty ? '' : form.toDraft(today: dayOf(_clock())),
  );

  Future<void> forget() => _write(SettingKey.draft, '');

  /// An empty form that starts where the last entry was made.
  Future<EntryForm> start() async => EntryForm(
    kind: EntryKind.expense,
    accountId: await _settings.read(SettingKey.lastAccount),
    currency: switch (await _settings.read(SettingKey.lastCurrency)) {
      null || '' => null,
      final code => Currency.of(code),
    },
  );

  Future<void> rememberUse(EntryForm form) async {
    await _write(SettingKey.lastAccount, form.accountId!);
    if (form.kind != EntryKind.transfer) {
      await _write(SettingKey.lastCurrency, form.currency?.code ?? '');
    }
  }

  Future<void> _write(SettingKey key, String value) =>
      _settings.write(key, value, now: _clock().toUtc());
}
