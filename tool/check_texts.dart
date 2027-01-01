/// Holds the texts of the app to the translation files (`FND-008`
/// acceptance 1): no text is written in a file that builds widgets, no
/// sentence and no sign of a currency anywhere in the app, and the generated
/// code matches the translations. `--write` regenerates that code. What is
/// said of the user's money is looked at too.
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const folder = 'app/lib';
const translations = '$folder/l10n';

/// Written at the end of a line whose text nobody reads: a name used by code.
/// For a text of several lines, at the end of the line before it.
const exemption = '// not shown:';

final _widgets = RegExp(
  'package:(?:material_ui|cupertino_ui|flutter/(?:widgets|material|cupertino)'
  r'\.dart)',
);

/// The texts written in [source]. A file that builds widgets has none; another
/// one has keys and names for code, which are single words. A route is not a
/// text: "/home".
List<String> checkTexts(String path, String source) {
  final parsed = parseString(content: source, path: path);
  final buildsWidgets = parsed.unit.directives
      .whereType<UriBasedDirective>()
      .any((directive) => _widgets.hasMatch('${directive.uri}'));
  final visitor = _Visitor(showsAll: buildsWidgets || path.contains('/ui/'));
  parsed.unit.accept(visitor);
  final lines = source.split('\n');
  return [
    for (final (offset, text, whole) in visitor.found)
      if (parsed.lineInfo.getLocation(offset).lineNumber case final line
          when !lines[line - 1].contains(exemption) &&
              (whole == null ||
                  !_isExempt(
                    lines[parsed.lineInfo.getLocation(whole).lineNumber - 2],
                  )))
        '$path:$line: "$text" is written here. Move it to $translations',
  ];
}

/// Whether [line] speaks for the text that begins under it, and not for one of
/// its own.
bool _isExempt(String line) => switch (line.indexOf(exemption)) {
  -1 => false,
  final at => !line.substring(0, at).contains(RegExp('[\'"]')),
};

/// In French a line never begins with one of these: the space before it holds
/// it to its word.
final _loose = RegExp(' [:;?!%€»]|« ');

/// The French texts of [arb] where a line can break before a colon.
List<String> checkSpaces(String path, String arb) => [
  for (final MapEntry(:key, :value)
      in (jsonDecode(arb) as Map<String, dynamic>).entries)
    if (!key.startsWith('@') && _loose.hasMatch('$value'))
      '$path: "$key" has a space that breaks. Write \\u00a0',
];

/// What the app says about the money of the user: the insights, the
/// suggestions, the reminders, and the pages that work something out.
final _facts = RegExp(
  '^(?:insight|suggest|reminder|saving|review|afford|horizon|shortfall|'
  'usual|cost|budget|use(?:Times|Count)|seriesPrice|limitIs|monthLeft)',
);

/// What an insight or a suggestion says is held to more words, whatever the
/// page its text was written for. Not what the ledger proved (`GRD-007`): that
/// may say what was saved.
final _advised = RegExp(
  '^(?:(?:insight|suggest|usual)[A-Z]|seriesPrice(?:More|Less)|limitIs|'
  'monthLeft|budgetRunsOut)',
);
final _figure = RegExp(r'\d');

/// What is filled in, and the number a plural begins with. A word in braces
/// right after another one is what a choice says.
final _filled = RegExp(
  r'(?<![\p{L}\d])\{[a-zA-Z]+\}|=\d+(?=\{)',
  unicode: true,
);

/// What is owed to somebody, which is a fact: "vous devez {amount}".
final _debt = RegExp(
  r'vous devez (?:maintenant )?\{amount\}',
  caseSensitive: false,
);

RegExp _words(List<String> words) => RegExp(
  '(?<!\\p{L})(?:${words.join('|')})',
  caseSensitive: false,
  unicode: true,
);

/// What tells the user what to do (`GRD-004`).
final RegExp _advice = _words([
  'you should',
  'you must',
  'we recommend',
  'we advise',
  'recommend',
  'suitable',
  'devrais',
  'devriez',
  'recommand',
  'vous devez',
  'tu dois',
  'il faut',
  'adaptée?s? à',
  'nous conseill',
  'je conseill',
]);

/// What blames or alarms (`GRD-013`).
final _blame = RegExp(
  '!|'
  r'(?<!\p{L})(?:'
  r'overspen|streak|score|other users|bad(?!\p{L})|danger|alert|'
  r'excès|mauvais choix|série(?!\p{L})|autres utilisateurs|alerte|'
  'attention)',
  caseSensitive: false,
  unicode: true,
);

/// What gives a range the look of a certainty (`GRD-012`).
final RegExp _certainty = _words([
  'probab',
  r'chances?(?!\p{L})',
  'confiden',
  r'sure(?!\p{L})',
  r'sûrs?(?!\p{L})',
  r'sûres?(?!\p{L})',
  'vraisembl',
  'likely',
]);

/// The names of who sells money, and of what they sell (`GRD-002`). A loan is
/// a kind of account that the user has, never one that is offered.
final _providers = RegExp(
  r'(?<!\p{L})(?:BNP|Crédit (?:Agricole|Mutuel|Lyonnais)|Société Générale|'
  "Caisse d[’']Épargne|Banque Postale|Boursorama|BoursoBank|Fortuneo|"
  'Hello bank|Revolut|N26|Monzo|Wise|Western Union|MoneyGram|Remitly|PayPal|'
  'Lydia|BIAT|Attijari|Zitouna|Amen Bank|UIB|Mastercard|Visa|Edenred|Swile|'
  r'Pluxee|assurance[- ]vie|livret A|crypto)(?!\p{L})',
  unicode: true,
);

/// What speaks of a rate, and what says when to use one (`GRD-003`).
final RegExp _rates = _words([
  'taux',
  'référence',
  'conver',
  r'chang(?:e|er|é)(?!\p{L})',
  r'rates?(?!\p{L})',
  'reference',
  'exchange',
  'échang',
]);
final RegExp _timing = _words([
  r'now(?!\p{L})',
  'wait(?!ing for)',
  'good rate',
  'bad rate',
  'better',
  r'best(?!\p{L})',
  'cheap',
  'good time',
  'when to',
  'hurry',
  'soon',
  'maintenant',
  'attend(?:ez|re)',
  'bon taux',
  'mieux',
  'meilleur',
  'moins cher',
  'avantageux',
  'bon moment',
  'profite',
  'bientôt',
  "aujourd[’']hui",
  'today',
  "c[’']est le moment",
]);

/// What only an insight or a suggestion is refused: elsewhere these words can
/// speak of the phone, or of what the ledger proved (`GRD-007`).
final RegExp _judging = _words([
  'should',
  'fail',
  'better',
  'cheaper',
  'saved',
  'chance',
  'devrai',
  'devrie',
  'conseil',
  'trop',
  r'mal(?!\p{L})',
  'échec',
  'échou',
  'mieux',
  'moins cher',
  'économis',
]);

/// "The 1st", under the plural that means the first day.
const _ordinals = {'budgetMonthly'};

/// Those that say what is not certain, and the word that says so (`GRD-012`).
final _estimates = RegExp(
  '^(?:insightUnusual|insightUsualHere|suggestOverYear|suggestPutOff|'
  'seriesPriceMore|seriesPriceLess|'
  r'savingsDoneAbout|savingsEstimate|affordInto|reminderCheckAmount)$',
);
final RegExp _about = _words(['environ', 'estim', 'about']);

/// What is wrong in the texts of a translation file, [arb]: a figure that does
/// not come from the ledger or from the code (`GRD-001`), a name (`GRD-002`), a
/// word that judges, advises or promises.
List<String> checkInsights(String path, String arb) {
  final texts = {
    for (final MapEntry(:key, :value)
        in (jsonDecode(arb) as Map<String, dynamic>).entries)
      if (!key.startsWith('@')) key: '$value',
  };
  return [
    if (!texts.keys.any(_advised.hasMatch)) '$path: no insight is found in it',
    for (final MapEntry(:key, :value) in texts.entries)
      if (value.replaceAll(_debt, '').replaceAll(_filled, '')
          case final text) ...[
        if (_facts.hasMatch(key) &&
            !_ordinals.contains(key) &&
            _figure.hasMatch(text))
          '$path: "$key" says a figure that is written in it',
        if (_providers.firstMatch(text)?.group(0) case final name?)
          '$path: "$key" names "$name", which sells or is sold',
        if (_rates.hasMatch(text))
          if (_timing.firstMatch(text)?.group(0) case final word?)
            '$path: "$key" says "$word" of a rate',
        if ((_advice.firstMatch(text) ??
                    _blame.firstMatch(text) ??
                    (_facts.hasMatch(key)
                        ? _certainty.firstMatch(text)
                        : null) ??
                    (_advised.hasMatch(key) ? _judging.firstMatch(text) : null))
                ?.group(0)
            case final word?)
          '$path: "$key" says "$word", which judges or advises',
        if (_estimates.hasMatch(key) && !_about.hasMatch(text))
          '$path: "$key" does not say that it is an estimate',
      ],
  ];
}

final _letter = RegExp(r'\p{L}', unicode: true);

/// Two words in a row, or a letter English does not have.
final _sentence = RegExp(
  r'\p{L}{2,}[ \u00a0]\p{L}|(?![A-Za-z])\p{L}',
  unicode: true,
);

/// Where it goes and what is around it is the business of `CurrencyFormat`.
final _currencySign = RegExp(r'\p{Sc}', unicode: true);
final _route = RegExp(r'^/[a-z/:-]*$');

final class _Visitor extends RecursiveAstVisitor<void> {
  new({required this.showsAll});

  final bool showsAll;

  /// Each text with its place, and the one of the text of several lines that it
  /// is a piece of.
  final List<(int, String, int?)> found = [];

  void _text(AstNode node, String text, {required int? whole}) {
    final isShown = showsAll
        ? _letter.hasMatch(text) && !_route.hasMatch(text)
        : _sentence.hasMatch(text);
    if (isShown || _currencySign.hasMatch(text)) {
      found.add((node.offset, text, whole));
    }
  }

  // The names of files.
  @override
  void visitImportDirective(ImportDirective node) {}
  @override
  void visitExportDirective(ExportDirective node) {}
  @override
  void visitPartDirective(PartDirective node) {}
  @override
  void visitPartOfDirective(PartOfDirective node) {}

  /// A pattern looks for a text and shows none.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'RegExp') super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) =>
      _text(node, node.value, whole: node.isMultiline ? node.offset : null);

  @override
  void visitInterpolationString(InterpolationString node) => _text(
    node,
    node.value,
    whole: switch (node.parent) {
      final StringInterpolation all when all.isMultiline => all.offset,
      _ => null,
    },
  );
}

Map<String, String> _generated() => {
  for (final file in Directory(translations).listSync().whereType<File>())
    if (file.path.endsWith('.dart')) file.path: file.readAsStringSync(),
};

void main(List<String> arguments) {
  final before = _generated();
  final result = Process.runSync('flutter', [
    'gen-l10n',
  ], workingDirectory: 'app');
  if (result.exitCode != 0) {
    stderr.write('${result.stdout}${result.stderr}');
    exitCode = 1;
    return;
  }
  final after = _generated();
  final problems = <String>[];
  if (!arguments.contains('--write')) {
    for (final path in {...before.keys, ...after.keys}) {
      if (before[path] == after[path]) continue;
      problems.add(
        '$path is older than the translations: run '
        '"dart run tool/check_texts.dart --write"',
      );
      // What is committed stays as it was, so that a second run says the same.
      if (before[path] case final text?) File(path).writeAsStringSync(text);
    }
  }
  final files = Directory(folder)
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .where((file) => !file.path.startsWith(translations))
      .toList();
  for (final file in files) {
    problems.addAll(checkTexts(file.path, file.readAsStringSync()));
  }
  for (final file in Directory(translations).listSync().whereType<File>()) {
    if (!file.path.endsWith('.arb')) continue;
    final arb = file.readAsStringSync();
    problems.addAll(checkInsights(file.path, arb));
    if (file.path.endsWith('_fr.arb')) {
      problems.addAll(checkSpaces(file.path, arb));
    }
  }
  problems.forEach(stderr.writeln);
  stdout.writeln(
    'check_texts: ${problems.length} problem(s) in ${files.length} files',
  );
  if (problems.isNotEmpty || files.isEmpty) exitCode = 1;
}
