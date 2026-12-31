import 'package:engines/engines.dart';
import 'package:expense_manager/l10n/app_localizations.dart';
import 'package:expense_manager/ui/backup/passphrase_field.dart';
import 'package:expense_manager/ui/formats.dart';
import 'package:material_ui/material_ui.dart';

/// What is still wrong with a new passphrase that was typed twice, for the
/// button that waits for it. Null when nothing is.
String? passphraseMissing(
  AppLocalizations texts,
  String first,
  String second,
) => strengthOf(first) == .tooShort
    ? texts.passphraseTooShort
    : first != second
    ? texts.passphraseDiffers
    : null;

/// Asks for a new passphrase twice, and says how hard it is to guess.
class NewPassphrase extends StatelessWidget {
  const new({
    required this.first,
    required this.second,
    required this.onChanged,
    required this.onDone,
    this.isEnabled = true,
    super.key,
  });

  final TextEditingController first;
  final TextEditingController second;
  final VoidCallback onChanged;

  /// The key of the keyboard that ends the typing, once nothing is missing.
  final VoidCallback onDone;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (one, other) = (first.text, second.text);
    final strength = strengthOf(one);
    final isReady = passphraseMissing(texts, one, other) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PassphraseField(
          label: texts.passphrase,
          controller: first,
          isEnabled: isEnabled,
          onChanged: onChanged,
        ),
        if (one.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(switch (strength) {
            PassphraseStrength.tooShort => texts.passphraseMissing(
              passphraseLength - one.runes.length,
            ),
            PassphraseStrength.weak => texts.passphraseWeak,
            PassphraseStrength.good => texts.passphraseGood,
            PassphraseStrength.strong => texts.passphraseStrong,
          }),
        ],
        if (one != one.trimRight()) ...[
          const SizedBox(height: 8),
          Text(texts.passphraseSpace),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: isEnabled
                  ? () {
                      first.text = one.trimRight();
                      second.text = other.trimRight();
                      onChanged();
                    }
                  : null,
              child: Text(texts.passphraseSpaceOff),
            ),
          ),
        ],
        const SizedBox(height: 20),
        PassphraseField(
          label: texts.passphraseAgain,
          controller: second,
          isEnabled: isEnabled,
          onChanged: onChanged,
          onDone: isReady && isEnabled ? onDone : () {},
        ),
      ],
    );
  }
}
