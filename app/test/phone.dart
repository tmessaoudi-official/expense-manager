import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:engines/engines.dart' show Day;
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ledger/ledger.dart';
import 'package:expense_manager/platform/network.dart';
import 'package:expense_manager/platform/phone_reminders.dart';
import 'package:expense_manager/reminders/reminders.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:store/store.dart';
import 'package:store/testing.dart';

import 'rates/network.dart';
import 'reminders/fake_reminders.dart';

/// The smallest phone the layouts must hold on, and an ordinary one.
const smallPhone = Size(320, 568);
const ordinaryPhone = Size(412, 892);

/// As long as the longest screen, to see the end of it at once.
const longPhone = Size(320, 6000);

/// Held sideways, between the bars of the system and beside its notch.
const sidewaysPhone = Size(800, 360);

/// French, English, and a language read from right to left whose texts are
/// longer than both (`FND-008`).
enum TestLanguage { french, english, rightToLeft }

/// The day of every test: a Tuesday.
final testNow = DateTime(2026, 12, 22, 9, 30);
final testDay = Day(2026, 12, 22);

int _identifiers = 0;

Change testChange({Duration later = Duration.zero, Day? on}) => Change(
  at: testNow.add(later).toUtc(),
  today: on ?? dayOf(testNow),
  newId: () =>
      '0198c0de-0000-7000-9000-'
      '${(++_identifiers).toRadixString(16).padLeft(12, '0')}',
);

/// Shows the app as if the ledger were in the state [view]. An open one is in
/// memory, and holds what [ledger] writes in it. The app killed and started
/// again is given the [store] it had. The [clock] stands still unless the test
/// moves it. Without [reminders], or when nobody [keepsReminders], none is
/// handed to the phone.
Future<Store> showApp(
  WidgetTester tester, {
  StartView view = StartView.ready,
  TestLanguage language = TestLanguage.french,
  Brightness brightness = Brightness.light,
  Size phone = ordinaryPhone,
  double textScale = 1,
  bool isBold = false,
  Future<void> Function(Store)? ledger,
  Store? store,
  RecordingNetwork? network,
  FakeReminders? reminders,
  bool keepsReminders = true,
  DateTime Function()? clock,
  List<Override> overrides = const [],
  ProviderListenable<StartView>? views,
}) async {
  tester.view
    ..physicalSize = phone
    ..devicePixelRatio = 1;
  if (phone == sidewaysPhone) {
    const bars = FakeViewPadding(left: 48, top: 24, bottom: 24);
    tester.view
      ..padding = bars
      ..viewPadding = bars;
  }
  final isRightToLeft = language == TestLanguage.rightToLeft;
  tester.platformDispatcher
    ..platformBrightnessTestValue = brightness
    ..textScaleFactorTestValue = textScale
    ..localesTestValue = [
      Locale(language == TestLanguage.french ? 'fr' : 'en'),
    ];
  // Only when asked: a test may have set the others before.
  if (isBold) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(boldText: true);
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final opened = store ?? memoryStore();
  if (store == null) addTearDown(opened.close);
  // In real time: opening it waits for more than the clock of a test.
  await tester.runAsync(() async {
    await opened.settings.read(SettingKey.language);
    await ledger?.call(opened);
  });

  final chosen = StreamController<Language>.broadcast();
  addTearDown(chosen.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (views == null)
          startViewProvider.overrideWithValue(view)
        else
          startViewProvider.overrideWith((ref) => ref.watch(views)),
        storeProvider.overrideWithValue(opened),
        clockProvider.overrideWithValue(clock ?? () => testNow),
        networkProvider.overrideWithValue(network ?? RecordingNetwork()),
        phoneRemindersProvider.overrideWithValue(reminders ?? FakeReminders()),
        if (reminders == null || !keepsReminders)
          reminderKeeperProvider.overrideWith(IdleKeeper.new),
        languageProvider.overrideWith((ref) async* {
          yield Language.system;
          yield* chosen.stream;
        }),
        saveLanguageProvider.overrideWithValue(
          (language) async => chosen.add(language),
        ),
        if (isRightToLeft)
          translationsProvider.overrideWithValue([
            const _LongTexts(),
            const _RightToLeft(),
            ...GlobalMaterialLocalizations.delegates,
          ]),
        ...overrides,
      ],
      child: const ExpenseManagerApp(),
    ),
  );
  await letLedgerWork(tester);
  // Settles on its own, except where something waits for ever.
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(seconds: 1));
  return opened;
}

/// Lets the ledger finish what it was asked. Its transactions wait for real
/// time, which stands still between two frames of a test.
Future<void> letLedgerWork(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

/// Waits for what is made beside, in real time: a file that is sealed or
/// opened. What moves for ever, such as a bar of progress, is no obstacle.
/// Two pages show the same word for a while when one takes the place of the
/// other: then it [isOnce] no more.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  bool isOnce = true,
}) async {
  for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(finder, isOnce ? findsOneWidget : findsWidgets);
  await letLedgerWork(tester);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The same for what no screen shows, such as a file that goes.
Future<void> waitUntil(WidgetTester tester, bool Function() isDone) async {
  for (var i = 0; i < 400 && !isDone(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(isDone(), isTrue);
}

/// What the ledger answers.
Future<T> readLedger<T>(WidgetTester tester, Future<T> read) async {
  T? value;
  var isDone = false;
  unawaited(
    read.then((given) {
      value = given;
      isDone = true;
    }),
  );
  for (var tries = 0; tries < 20 && !isDone; tries++) {
    await letLedgerWork(tester);
  }
  expect(isDone, isTrue, reason: 'the ledger never answered');
  return value as T;
}

/// Fails when a text on the screen is cut, which raises no error by itself.
void expectNothingCut(WidgetTester tester) {
  for (final text in tester.renderObjectList<RenderParagraph>(
    find.byElementPredicate((e) => e.renderObject is RenderParagraph),
  )) {
    final words = text.text.toPlainText();
    expect(text.didExceedMaxLines, isFalse, reason: 'cut: "$words"');
    // Some boxes fade the lines they have no room for, and say nothing.
    expect(
      text.getMaxIntrinsicHeight(text.size.width),
      lessThanOrEqualTo(text.size.height + 0.5),
      reason: 'a line is missing: "$words"',
    );
    expect(
      text.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(text.size.width + 0.5),
      reason: 'a word is broken: "$words"',
    );
  }
}

final class _RightToLeft extends LocalizationsDelegate<WidgetsLocalizations> {
  const new();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      SynchronousFuture(const _RightToLeftWidgets());

  @override
  bool shouldReload(_RightToLeft old) => false;
}

final class _RightToLeftWidgets extends DefaultWidgetsLocalizations {
  const new();

  @override
  TextDirection get textDirection => TextDirection.rtl;
}

final class _LongTexts extends LocalizationsDelegate<AppLocalizations> {
  const new();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(_LongAppLocalizations());

  @override
  bool shouldReload(_LongTexts old) => false;
}

/// Every French text, a third longer and with accents on it: a text that is
/// written in the code instead of the translations shows at once.
final class _LongAppLocalizations implements AppLocalizations {
  static final _texts = jsonDecode(
    File('lib/l10n/app_fr.arb').readAsStringSync(),
  ) as Map<String, Object?>;

  @override
  String get localeName => 'fr';

  @override
  Object? noSuchMethod(Invocation invocation) {
    final name = RegExp('"(.*)"').firstMatch('${invocation.memberName}')![1];
    var text = _texts[name]! as String;
    // Of the forms of each plural or choice, the last one.
    text = text.replaceAllMapped(
      _plural,
      (of) => _many.firstMatch(of[0]!)![1]!,
    );
    final about = _texts['@$name'] as Map<String, Object?>?;
    final named = about?['placeholders'] as Map<String, Object?>? ?? const {};
    for (final (index, key) in named.keys.indexed) {
      text = text.replaceAll(
        '{$key}',
        '${invocation.positionalArguments[index]}',
      );
    }
    return pseudo(text);
  }

  static const _form = r'\{(?:[^{}]|\{\w+\})*\}';
  static final _plural = RegExp(
    r'\{\w+, (?:plural|select),(?:\s*[=\w]+'
    '$_form'
    r')+\s*\}',
  );
  static final _many = RegExp(r'other\{((?:[^{}]|\{\w+\})*)\}');
}

String pseudo(String text) {
  const vowels = {'a': 'åå', 'e': 'ē', 'i': 'ï', 'o': 'øø', 'u': 'ů'};
  return text.split('').map((c) => vowels[c] ?? c).join();
}
