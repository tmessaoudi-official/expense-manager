import 'dart:ui';

import 'package:expense_manager/start/start.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The language of the interface, a preference of this phone (`FND-008`).
enum Language {
  system(null),
  french(Locale('fr')),
  english(Locale('en'));

  new(this.locale);

  /// Null to follow the phone.
  final Locale? locale;

  static const settingKey = 'language';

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
      .map((all) => Language.ofSetting(all[Language.settingKey])),
);

/// Saves a choice. The screens follow [languageProvider].
final saveLanguageProvider = Provider<Future<void> Function(Language)>(
  (ref) =>
      (language) => ref
          .read(storeProvider)
          .settings
          .write(
            Language.settingKey,
            language.name,
            now: DateTime.now().toUtc(),
          ),
);

/// The first language of the phone that the app speaks. A phone set to Arabic
/// gets French until Arabic is there (`DCN-019`), any other gets English.
Locale resolveLocale(List<Locale>? phone, Iterable<Locale> _) {
  final wanted = [
    for (final locale in phone ?? <Locale>[]) locale.languageCode,
  ];
  for (final code in wanted) {
    if (code == 'fr' || code == 'en') return Locale(code);
  }
  return Locale(wanted.contains('ar') ? 'fr' : 'en');
}
