import 'dart:async';

import 'package:expense_manager/backup/backups.dart';
import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/budgets.dart';
import 'package:expense_manager/ledger/foresight.dart';
import 'package:expense_manager/ledger/health.dart';
import 'package:expense_manager/ledger/hidden_amounts.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/ledger/months.dart';
import 'package:expense_manager/ledger/worth.dart';
import 'package:expense_manager/ledger/zakat.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/receipts/receipt_desk.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/backup/backup_screen.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/budget/budget_words.dart';
import 'package:expense_manager/ui/categories/categories_screen.dart';
import 'package:expense_manager/ui/categories/payees_screen.dart';
import 'package:expense_manager/ui/entry/pickers.dart';
import 'package:expense_manager/ui/erase_everything.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/health_screen.dart';
import 'package:expense_manager/ui/hijri_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/lock_settings.dart';
import 'package:expense_manager/ui/moving/moving_screen.dart';
import 'package:expense_manager/ui/rates/contacts_screen.dart';
import 'package:expense_manager/ui/rates/conversions_screen.dart';
import 'package:expense_manager/ui/rates/rates_screen.dart';
import 'package:expense_manager/ui/reminders/reminders_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';

/// What the user owns, then the settings (`SCR-022`).
class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  /// Two taps closer than this were meant as one.
  static const _sameTap = Duration(seconds: 2);

  /// Since when, once the user made it forget.
  static DateTime? _learnsSince(WidgetRef ref) {
    final since = int.tryParse(
      ref.watch(settingsProvider).value?[SettingKey.learnsSince] ?? '',
    );
    return since == null ? null : DateTime.fromMillisecondsSinceEpoch(since);
  }

  /// The app learns the categories from now on (`RUL-004`).
  Future<void> _forget(BuildContext context, WidgetRef ref) async {
    final (texts, messenger) = (context.texts, undoMessenger(context));
    final settings = ref.read(storeProvider).settings;
    final now = ref.read(clockProvider)().toUtc();
    final since = '${now.millisecondsSinceEpoch}';
    String? before;
    var isAgain = false;
    final isDone = await tryToSave(
      context,
      () => settings.change(.learnsSince, (value) {
        before = value;
        // The second of two taps leaves the undo of the first.
        final last = int.tryParse(value ?? '');
        isAgain =
            last != null &&
            now.millisecondsSinceEpoch - last >= 0 &&
            now.millisecondsSinceEpoch - last < _sameTap.inMilliseconds;
        return isAgain ? value : since;
      }, now: now),
    );
    if (!isDone || isAgain) return;
    offerUndo(
      messenger,
      texts,
      done: (_) => texts.forgetDone,
      onUndo: () async {
        var isOurs = false;
        await settings.change(.learnsSince, (value) {
          isOurs = value == since;
          return isOurs ? before : value;
        }, now: now);
        if (!isOurs) throw const UndoTooLate();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: PageTitle(texts.settingsTitle)),
      body: SingleChildScrollView(
        // The bar of the phone is drawn over the page.
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ref.watch(breachesProvider).value case final count?
                when count > 0)
              LedgerTile(
                leading: Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: texts.healthFound(count),
                onTap: () => openPage(context, const HealthScreen()),
              ),
            if (ref.watch(backupDueProvider).value ?? false)
              LedgerTile(
                leading: const Icon(Icons.history),
                title: ref.watch(lastBackupProvider) == null
                    ? texts.backupNone
                    : texts.backupDue,
                onTap: () => openPage(context, const BackupScreen()),
              ),
            if (ref.watch(driveNoticeProvider).value case final notice?)
              LedgerTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: context.driveNotice(notice),
                onTap: () => openPage(context, const DriveScreen()),
              ),
            _Section(texts.settingsMoney),
            _PageTile(
              Icons.account_balance_outlined,
              texts.accountsTitle,
              const AccountsScreen(),
            ),
            _PageTile(
              Icons.category_outlined,
              texts.categoriesTitle,
              const CategoriesScreen(),
            ),
            _PageTile(
              Icons.storefront_outlined,
              texts.payeesTitle,
              const PayeesScreen(),
            ),
            _PageTile(
              Icons.volunteer_activism_outlined,
              texts.zakatTitle,
              const ZakatScreen(),
              // The day only: its sums are on its page and nowhere else.
              note: switch (ref.watch(zakatEndProvider)) {
                final day? => texts.zakatComplete(context.wholeDay(day)),
                null => null,
              },
            ),
            _Section(texts.settingsCurrencies),
            _PageTile(
              Icons.currency_exchange,
              texts.ratesTitle,
              const RatesScreen(),
            ),
            _PageTile(
              Icons.sync_alt,
              texts.conversionsTitle,
              const ConversionsScreen(),
            ),
            _Section(texts.settingsDates),
            _PageTile(
              Icons.notifications_outlined,
              texts.remindersTitle,
              const RemindersScreen(),
            ),
            const _WeekStart(),
            _PageTile(
              Icons.dark_mode_outlined,
              texts.hijriTitle,
              const HijriScreen(),
            ),
            _Section(texts.settingsOccasional),
            SwitchListTile(
              title: Text(texts.settingsUsualOut),
              value: ref.watch(usualLeavesOccasionalOutProvider),
              onChanged: (isOn) => tryToSave(
                context,
                () => leaveOccasionalOutOfUsual(ref, isOn: isOn),
              ),
            ),
            SwitchListTile(
              title: Text(texts.settingsOccasionalOut),
              value: ref.watch(leavesOccasionalOutProvider),
              onChanged: (isOn) =>
                  tryToSave(context, () => leaveOccasionalOut(ref, isOn: isOn)),
            ),
            SwitchListTile(
              title: Text(texts.settingsBudgetsOut),
              value: ref.watch(budgetsLeaveOccasionalOutProvider),
              onChanged: (isOn) => tryToSave(
                context,
                () => leaveOccasionalOutOfBudgets(ref, isOn: isOn),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(texts.settingsOccasionalNote),
            ),
            _Section(texts.settingsLearned),
            if (ref.watch(keptProvider).value case (:final kept, :final all)
                when all > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: WholeWords(texts.keptProposals(kept, all)),
              ),
            ListTile(
              leading: const Icon(Icons.restart_alt),
              title: Text(texts.forgetTitle),
              subtitle: Text(switch (_learnsSince(ref)) {
                null => texts.forgetNote,
                final since => texts.forgetSince(
                  context.dayInside(
                    dayOf(since),
                    today: ref.watch(todayProvider),
                  ),
                ),
              }),
              onTap: () => _forget(context, ref),
            ),
            _Section(texts.settingsPrivacy),
            const _HiddenAmounts(),
            SwitchListTile(
              title: Text(texts.settingsPhotos),
              subtitle: Text(texts.settingsPhotosNote),
              value: ref.watch(keepsPhotosProvider),
              onChanged: (isOn) =>
                  tryToSave(context, () => keepPhotos(ref, isOn: isOn)),
            ),
            _PageTile(
              Icons.lock_outline,
              texts.lockTitle,
              const LockSettings(),
            ),
            _PageTile(
              Icons.public,
              texts.contactsTitle,
              const ContactsScreen(),
            ),
            _Section(texts.settingsData),
            _PageTile(
              Icons.save_outlined,
              texts.backupTitle,
              const BackupScreen(),
            ),
            _PageTile(
              Icons.fact_check_outlined,
              texts.healthTitle,
              const HealthScreen(),
            ),
            _PageTile(
              Icons.move_to_inbox_outlined,
              texts.movingTitle,
              const MovingScreen(),
              note: texts.movingNote,
            ),
            _Section(texts.settingsLanguage),
            RadioGroup<Language>(
              groupValue: ref.watch(languageProvider).value,
              onChanged: (language) {
                if (language == null) return;
                unawaited(
                  tryToSave(
                    context,
                    () => ref.read(saveLanguageProvider)(language),
                  ),
                );
              },
              child: Column(
                children: [
                  for (final language in Language.values)
                    RadioListTile(
                      value: language,
                      title: Text(switch (language) {
                        Language.system => texts.languageSystem,
                        Language.french => texts.languageFrench,
                        Language.english => texts.languageEnglish,
                      }),
                    ),
                ],
              ),
            ),
            _Section(texts.startOver),
            LedgerTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: Theme.of(context).colorScheme.error,
              ),
              title: texts.lockErase,
              onTap: () => openPage(context, const EraseScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const new(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: FormTitle(name),
  );
}

/// The way to a page of its own.
class _PageTile extends StatelessWidget {
  const new(this.icon, this.name, this.page, {this.note});

  final IconData icon;
  final String name;
  final Widget page;
  final String? note;

  @override
  Widget build(BuildContext context) => LedgerTile(
    leading: Icon(icon),
    title: name,
    subtitle: note,
    onTap: () => openPage(context, page),
  );
}

/// The day that weeks are counted from.
class _WeekStart extends ConsumerWidget {
  const new();

  Future<void> _pick(BuildContext context, WidgetRef ref, int current) async {
    final picked = await showSheet<int>(
      context,
      ListView(
        shrinkWrap: true,
        children: [
          for (var day = DateTime.monday; day <= DateTime.sunday; day++)
            Builder(
              builder: (context) => ListTile(
                title: Text(toBeginningOfSentenceCase(context.weekday(day))),
                selected: day == current,
                trailing: day == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(day),
              ),
            ),
        ],
      ),
    );
    if (picked == null || picked == current || !context.mounted) return;
    await tryToSave(
      context,
      () => ref
          .read(storeProvider)
          .identity
          .startWeeksOn(picked, ref.read(changeProvider)()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    // It is kept with the owner, who comes with the first account.
    if (ref.watch(ownerProvider).value == null) return const SizedBox.shrink();
    final day = ref.watch(firstWeekdayProvider);
    return LedgerTile(
      leading: const Icon(Icons.calendar_view_week_outlined),
      title: texts.settingsWeekStart,
      subtitle: texts.settingsWeekStartNote(
        toBeginningOfSentenceCase(context.weekday(day)),
      ),
      onTap: () => _pick(context, ref, day),
    );
  }
}

/// Amounts nobody reads over a shoulder (`TRU-004`).
class _HiddenAmounts extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = context.texts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          title: Text(texts.hideAmounts),
          value: ref.watch(hidesAmountsProvider),
          onChanged: (isOn) =>
              tryToSave(context, () => hideAmounts(ref, isOn: isOn)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            [
              texts.hideAmountsNote,
              ?switch (ref.watch(screenshotsAreProvider).value) {
                .asAsked => texts.hideAmountsBlocks,
                .alwaysBlocked => texts.screenshotsAlwaysBlocked,
                .neverBlocked || null => null,
              },
            ].join(' '),
          ),
        ),
      ],
    );
  }
}
