import 'package:engines/engines.dart';
import 'package:expense_manager/ledger/places.dart';
import 'package:expense_manager/moving/former_files.dart';
import 'package:expense_manager/moving/moving_draft.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:store/store.dart';

import '../ledger_fixture.dart';
import '../phone.dart';

/// Stands in for the dialog of the phone.
final class FakeFormerFiles implements FormerFiles {
  /// What the user picks next. Null closes the dialog.
  FormerFile? picked = formerFile();

  /// What comes instead.
  Exception? refuses;

  @override
  Future<FormerFile?> pick({void Function()? onPicked}) async {
    if (refuses case final reason?) throw reason;
    if (picked == null) return null;
    onPicked?.call();
    return picked;
  }
}

List<Override> withFormer(FakeFormerFiles files) => [
  formerFilesProvider.overrideWithValue(files),
];

/// The history of another app, invented: a life in Tunis, then in France, with
/// one of everything that the import has a question about.
FormerFile formerFile({
  String sha256 = 'abc',
  List<FormerRow> more = const [],
  List<FormerRepeat> repeats = const [],
}) => (name: 'histoire.mmbak', sha256: sha256, ledger: _former(more, repeats));

FormerLedger _former(List<FormerRow> more, List<FormerRepeat> repeats) {
  var id = 0;
  FormerRow row(
    FormerKind kind,
    String day,
    String amount, {
    String on = 'bank',
    String? of,
    String? pair,
    String text = '',
  }) => FormerRow(
    id: 'r${++id}',
    kind: kind,
    day: day,
    accountId: on,
    amount: amount,
    categoryId: of,
    pairId: pair,
    text: text,
  );
  return FormerLedger(
    accounts: const [
      FormerAccount(
        id: 'bank',
        name: 'Compte courant',
        currencyCode: 'EUR',
        kind: .current,
      ),
      FormerAccount(
        id: 'cash',
        name: 'Poche',
        currencyCode: 'EUR',
        kind: .cash,
      ),
      FormerAccount(
        id: 'tunis',
        name: 'Caisse de Tunis',
        currencyCode: 'TND',
        kind: .cash,
      ),
      FormerAccount(
        id: 'old',
        name: 'Ancien livret',
        currencyCode: 'EUR',
        kind: .savings,
        isClosed: true,
      ),
    ],
    categories: const [
      FormerCategory(id: 'food', name: 'Courses'),
      FormerCategory(id: 'garden', name: 'Potager'),
      FormerCategory(id: 'pay', name: 'Salaire'),
      FormerCategory(id: 'loans', name: 'Prêts'),
      FormerCategory(id: 'mariane', name: 'Mariane', parentId: 'loans'),
      FormerCategory(id: 'marianne', name: 'Marianne', parentId: 'loans'),
      FormerCategory(id: 'omar', name: 'Omar', parentId: 'loans'),
      FormerCategory(id: 'trip', name: 'Voyage Lisbonne'),
    ],
    rows: [
      for (var month = 1; month <= 6; month++) ...[
        row(.expense, '2023-0$month-03', '20.5', on: 'tunis', of: 'food'),
        row(.expense, '2023-0$month-09', '12', on: 'tunis', of: 'food'),
      ],
      for (var month = 1; month <= 9; month++) ...[
        row(.income, '2024-0$month-05', '2000', of: 'pay', text: 'PAIE'),
        row(.expense, '2024-0$month-06', '45.20', of: 'food', text: 'marché'),
      ],
      for (var day = 1; day <= 6; day++)
        row(.expense, '2024-03-0$day', '30', of: 'garden', text: 'graines'),
      row(.expense, '2024-03-06', '30', of: 'garden', text: 'graines'),
      row(.movedOut, '2024-02-10', '200', pair: 'm1'),
      row(.movedIn, '2024-02-10', '200', on: 'cash', pair: 'm1'),
      row(.movedOut, '2024-02-12', '50', pair: 'm2'),
      row(.movedIn, '2024-02-12', '50', on: 'old', pair: 'm2'),
      row(.movedOut, '2024-08-12', '50', on: 'old', pair: 'm3'),
      row(.movedIn, '2024-08-12', '50', pair: 'm3'),
      for (final (day, amount) in [
        ('2024-06-01', '120'),
        ('2024-06-02', '60'),
        ('2024-06-04', '35.50'),
      ])
        row(.expense, day, amount, of: 'trip', text: 'musée'),
      row(.expense, '2024-04-01', '80', of: 'mariane'),
      row(.income, '2024-05-01', '30', of: 'marianne'),
      row(.expense, '2024-04-02', '25', of: 'omar'),
      row(.income, '2024-07-01', '100', of: 'omar', text: 'cadeau de mariage'),
      row(.expense, '2024-07-02', '15', of: 'loans'),
      row(.lowered, '2026-12-04', '7.50'),
      row(.expense, '2024-07-03', '0', of: 'food'),
      // The one that the user typed here too.
      row(.expense, '2026-12-22', '32.15', of: 'food', text: 'BARBES'),
      row(.expense, '2026-12-20', '6', of: 'garden', text: 'JARDINERIE'),
      ...more,
    ],
    repeats: [
      const FormerRepeat(
        id: 'rent',
        kind: .expense,
        pace: .monthly,
        next: '2027-01-02',
        accountId: 'bank',
        amount: '640',
        categoryId: 'food',
        text: 'Loyer du garage',
      ),
      const FormerRepeat(
        id: 'odd',
        kind: .expense,
        pace: null,
        next: '2027-01-04',
        accountId: 'bank',
        amount: '9.99',
        text: 'Musique',
      ),
      ...repeats,
    ],
  );
}

/// What the user would see first of [file].
Future<MovingDraft> draftOf(Store store, [FormerFile? file]) async =>
    MovingDraft.of(
      file: file ?? formerFile(),
      today: testDay,
      now: testNow.toUtc(),
      ground: (
        accounts: await store.accounts.all(),
        categories: await store.categories.all(),
        series: await store.series.all(testDay),
        loans: await store.loans.all(testDay),
        known: await store.moving.knownAccounts(),
        people: await store.moving.knownPeople(),
        language: 'fr',
      ),
      saved: await store.settings.read(.movingAnswers),
    );

/// The same life, with what was said to be owed before the app.
Future<void> fillOwedBefore(Store store) async {
  await fillLedger(store);
  for (final (name, minor) in const [('Salma', 2000), ('Omar', -1500)]) {
    await store.loans.start(
      name,
      Money(minor, Currency.of('EUR')),
      Day(2026, 12, 10),
      testChange(),
    );
  }
}

/// The ledger once that history took the place of what was typed in it.
Future<void> fillMoved(Store store) async {
  await fillLedger(store);
  final file = (await draftOf(store)).toWrite();
  await store.moving.save(
    file,
    testChange(),
    stamp: (await store.moving.preview(
      file,
      today: testDay,
      somebody: 'Quelqu’un',
    )).stamp,
    words: MovingWords(
      language: 'fr',
      somebody: 'Quelqu’un',
      countryOf: (currency) => Place.ofCurrency(currency).code,
    ),
  );
}
