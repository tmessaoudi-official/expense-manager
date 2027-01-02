import 'dart:ui';

import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:store/store.dart';

/// The language of the interface, a preference of this phone (`FND-008`).
enum Language {
  system(null),
  french(Locale('fr')),
  english(Locale('en'));

  new(this.locale);

  /// Null to follow the phone.
  final Locale? locale;

  static Language ofSetting(String? value) => values.firstWhere(
    (language) => language.name == value,
    orElse: () => system,
  );
}

final languageProvider = StreamProvider<Language>(
  (ref) => ref
      .watch(storeProvider)
      .settings
      .watchAll()
      .map((all) => Language.ofSetting(all[SettingKey.language])),
);

/// Saves a choice. The screens follow [languageProvider].
final saveLanguageProvider = Provider<Future<void> Function(Language)>(
  (ref) =>
      (language) => ref
          .read(storeProvider)
          .settings
          .write(
            SettingKey.language,
            language.name,
            now: DateTime.now().toUtc(),
          ),
);

/// The first language of the phone that the app speaks. A phone set to Arabic
/// gets French, any other that it does not speak gets English (`DCN-019`).
Locale resolveLocale(List<Locale>? phone, Iterable<Locale> _) {
  final wanted = [
    for (final locale in phone ?? <Locale>[]) locale.languageCode,
  ];
  for (final code in wanted) {
    if (code == 'fr' || code == 'en') return Locale(code);
  }
  return Locale(wanted.contains('ar') ? 'fr' : 'en');
}
