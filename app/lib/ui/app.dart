import 'dart:async';

import 'package:expense_manager/backup/drive_backups.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/health.dart';
import 'package:expense_manager/ledger/hidden_amounts.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/lock/gate.dart';
import 'package:expense_manager/rates/rates.dart';
import 'package:expense_manager/receipts/receipt_photos.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/amounts_scope.dart';
import 'package:expense_manager/ui/lock/lock_gate.dart';
import 'package:expense_manager/ui/message.dart';
import 'package:expense_manager/ui/settings_screen.dart';
import 'package:expense_manager/ui/shell.dart';
import 'package:expense_manager/ui/start_screen.dart';
import 'package:expense_manager/ui/tabs.dart';
import 'package:expense_manager/ui/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppTab.home.path,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => Shell(shell),
        branches: [
          for (final tab in AppTab.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => TabScreen(tab),
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// The translations of the app and of the widgets it uses. A test replaces
/// them to check a right-to-left layout.
final translationsProvider = Provider<List<LocalizationsDelegate<dynamic>>>(
  (ref) => AppLocalizations.localizationsDelegates,
);

final supportedLocalesProvider = Provider<List<Locale>>(
  (ref) => AppLocalizations.supportedLocales,
);

Widget _bars(BuildContext context, Widget? app) =>
    AnnotatedRegion(value: systemBars(Theme.of(context)), child: app!);

Widget _behindGate(BuildContext context, Widget? app) => _bars(
  context,
  Consumer(
    child: LockGate(child: app!),
    builder: (context, ref, app) => AmountsScope(
      isOn: ref.watch(hidesAmountsProvider),
      isShown: ref.watch(amountsShownProvider),
      onToggle: ref.read(amountsShownProvider.notifier).toggle,
      child: app!,
    ),
  ),
);

/// Nobody can tell whether the app has a lock: none of the ledger is shown.
class _LockNotRead extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Message(
          title: texts.recoveryTitle,
          sentence: texts.recoveryFailed,
          actions: [
            FilledButton(
              onPressed: () => ref.invalidate(settingsProvider),
              child: Text(texts.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}

class ExpenseManagerApp extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ExpenseManagerApp> createState() => _ExpenseManagerAppState();
}

class _ExpenseManagerAppState extends ConsumerState<ExpenseManagerApp> {
  late final AppLifecycleListener _lifecycle;
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(gateProvider.notifier).wasLeft();
        // Also while a backup takes the place of the ledger.
        if (ref.read(amountsShownProvider.exists)) {
          ref.read(amountsShownProvider.notifier).wasLeft();
        }
      },
      onShow: () => ref.read(gateProvider.notifier).cameBack(),
      onResume: () {
        switch (ref.read(startViewProvider)) {
          // Started by the system before the phone was unlocked.
          case StartView.locked:
            ref.read(openingProvider.notifier).tryAgain();
          case StartView.ready:
            // The day may have changed, and the background task written.
            ref.invalidate(todayProvider);
            ref.read(storeProvider).refresh();
            unawaited(ref.read(rateRefresherProvider).refresh());
            // The rights of the app may have changed, and the time zone.
            ref.invalidate(remindersAllowedProvider);
            unawaited(ref.read(reminderKeeperProvider.notifier).settle());
            _sendWhenDue();
          case _:
        }
      },
    );
  }

  void _sendWhenDue() => unawaited(
    ref.read(driveBackupsProvider)?.sendWhenDue(ref.read(storeProvider)),
  );

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // What a message says, and what it takes back, is of the ledger that goes.
    ref.listen(openingProvider, (_, opening) {
      if (!opening.isLoading) return;
      _messenger.currentState
        ?..clearSnackBars()
        ..removeCurrentSnackBar();
    });
    final isReady = ref.watch(startViewProvider) == StartView.ready;
    final choice = isReady ? ref.watch(languageProvider) : null;
    // A preference that cannot be read never keeps the app closed.
    final language = (choice?.hasError ?? false)
        ? Language.system
        : choice?.value;
    if (isReady) {
      ref
        ..watch(screenshotsProvider)
        ..watch(remindersFollowedProvider)
        ..watch(photosTidiedProvider);
      ref.listen(dailyLookProvider, (_, look) {
        // Once the date of the last one is known to be right.
        if (!look.isLoading) _sendWhenDue();
      });
      // Once the ledger is open, then when an account has another currency.
      ref.listen(
        currenciesProvider,
        (_, _) => unawaited(ref.read(rateRefresherProvider).refresh()),
      );
    }
    final gate = ref.watch(gateProvider);
    final delegates = ref.watch(translationsProvider);
    final locales = ref.watch(supportedLocalesProvider);
    String title(BuildContext context) => AppLocalizations.of(context).appName;
    if (language == null || gate == .reading || gate == .notRead) {
      return MaterialApp(
        scaffoldMessengerKey: _messenger,
        onGenerateTitle: title,
        debugShowCheckedModeBanner: false,
        builder: _bars,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        localizationsDelegates: delegates,
        supportedLocales: locales,
        localeListResolutionCallback: resolveLocale,
        home: gate == .notRead ? const _LockNotRead() : const StartScreen(),
      );
    }
    return MaterialApp.router(
      scaffoldMessengerKey: _messenger,
      onGenerateTitle: title,
      debugShowCheckedModeBanner: false,
      builder: _behindGate,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      localizationsDelegates: delegates,
      supportedLocales: locales,
      localeListResolutionCallback: resolveLocale,
      locale: language.locale,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
