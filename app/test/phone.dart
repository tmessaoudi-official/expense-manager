import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/start/language.dart';
import 'package:expense_manager/start/start.dart';
import 'package:expense_manager/ui/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The smallest phone the layouts must hold on, and an ordinary one.
const smallPhone = Size(320, 568);
const ordinaryPhone = Size(412, 892);

/// French, English, and a language read from right to left whose texts are
/// longer than both (`FND-008`).
enum TestLanguage { french, english, rightToLeft }

/// Shows the app as if the ledger were in the state [view].
Future<void> showApp(
  WidgetTester tester, {
  StartView view = StartView.ready,
  TestLanguage language = TestLanguage.french,
  Brightness brightness = Brightness.light,
  Size phone = ordinaryPhone,
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = phone
    ..devicePixelRatio = 1;
  final isRightToLeft = language == TestLanguage.rightToLeft;
  tester.platformDispatcher
    ..platformBrightnessTestValue = brightness
    ..textScaleFactorTestValue = textScale
    ..localesTestValue = [
      Locale(language == TestLanguage.french ? 'fr' : 'en'),
    ];
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final chosen = StreamController<Language>.broadcast();
  addTearDown(chosen.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        startViewProvider.overrideWithValue(view),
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
      ],
      child: const ExpenseManagerApp(),
    ),
  );
  // Settles on its own, except where something waits for ever.
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(seconds: 1));
}

/// Fails when a text on the screen is cut, which raises no error by itself.
void expectNothingCut(WidgetTester tester) {
  for (final text in tester.renderObjectList<RenderParagraph>(
    find.byElementPredicate((e) => e.renderObject is RenderParagraph),
  )) {
    final words = text.text.toPlainText();
    expect(text.didExceedMaxLines, isFalse, reason: 'cut: "$words"');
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
  Object? noSuchMethod(Invocation invocation) {
    final name = RegExp('"(.*)"').firstMatch('${invocation.memberName}')![1];
    var text = _texts[name]! as String;
    for (final value in invocation.positionalArguments) {
      text = text.replaceFirst(RegExp(r'\{\w+\}'), '$value');
    }
    return pseudo(text);
  }
}

String pseudo(String text) {
  const vowels = {'a': 'åå', 'e': 'ē', 'i': 'ï', 'o': 'øø', 'u': 'ů'};
  return text.split('').map((c) => vowels[c] ?? c).join();
}
