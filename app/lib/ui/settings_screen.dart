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
import 'package:expense_manager/ledger/zakat.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/accounts/accounts_screen.dart';
import 'package:expense_manager/ui/backup/backup_screen.dart';
import 'package:expense_manager/ui/backup/drive_screen.dart';
import 'package:expense_manager/ui/backup/drive_words.dart';
import 'package:expense_manager/ui/categories/categories_screen.dart';
import 'package:expense_manager/ui/categories/payees_screen.dart';
import 'package:expense_manager/ui/erase_everything.dart';
import 'package:expense_manager/ui/form.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:expense_manager/ui/health_screen.dart';
import 'package:expense_manager/ui/hijri_screen.dart';
import 'package:expense_manager/ui/ledger_tile.dart';
import 'package:expense_manager/ui/lock/lock_settings.dart';
import 'package:expense_manager/ui/rates/contacts_screen.dart';
import 'package:expense_manager/ui/rates/conversions_screen.dart';
import 'package:expense_manager/ui/rates/rates_screen.dart';
import 'package:expense_manager/ui/reminders/reminders_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_screen.dart';
import 'package:expense_manager/ui/zakat/zakat_words.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      body: ListView(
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
          for (final (icon, name, page) in [
            (
              Icons.account_balance_outlined,
              texts.accountsTitle,
              const AccountsScreen() as Widget,
            ),
            (
              Icons.category_outlined,
              texts.categoriesTitle,
              const CategoriesScreen(),
            ),
            (
              Icons.storefront_outlined,
              texts.payeesTitle,
              const PayeesScreen(),
            ),
            (Icons.currency_exchange, texts.ratesTitle, const RatesScreen()),
            (Icons.sync_alt, texts.conversionsTitle, const ConversionsScreen()),
            (
              Icons.notifications_outlined,
              texts.remindersTitle,
              const RemindersScreen(),
            ),
            (Icons.dark_mode_outlined, texts.hijriTitle, const HijriScreen()),
            (
              Icons.volunteer_activism_outlined,
              texts.zakatTitle,
              const ZakatScreen(),
            ),
            (Icons.public, texts.contactsTitle, const ContactsScreen()),
            (
              Icons.fact_check_outlined,
              texts.healthTitle,
              const HealthScreen(),
            ),
            (Icons.save_outlined, texts.backupTitle, const BackupScreen()),
            (Icons.lock_outline, texts.lockTitle, const LockSettings()),
          ])
            LedgerTile(
              leading: Icon(icon),
              title: name,
              // The day only: its sums are on its page and nowhere else.
              subtitle: switch (page) {
                ZakatScreen() => switch (ref.watch(zakatEndProvider)) {
                  final day? => texts.zakatComplete(context.wholeDay(day)),
                  null => null,
                },
                _ => null,
              },
              onTap: () => openPage(context, page),
            ),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FormTitle(texts.settingsOccasional),
          ),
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
          const _HiddenAmounts(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FormTitle(texts.settingsLanguage),
          ),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FormTitle(texts.startOver),
          ),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FormTitle(texts.amountsPrivacy),
        ),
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
