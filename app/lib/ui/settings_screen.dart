import 'dart:async';

import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/start/language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The settings (`SCR-022`). The language is the only one so far.
class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.settingsTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Semantics(
              header: true,
              child: Text(
                texts.settingsLanguage,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          RadioGroup<Language>(
            groupValue: ref.watch(languageProvider).value,
            onChanged: (language) {
              if (language == null) return;
              unawaited(ref.read(saveLanguageProvider)(language));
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
        ],
      ),
    );
  }
}
