import 'package:drift/drift.dart';
import 'package:engines/engines.dart';
import 'package:store/src/change.dart';
import 'package:store/src/database.dart';
import 'package:store/src/repositories/budget_repository.dart';
import 'package:store/src/repositories/running_limits.dart';
import 'package:store/src/whole_json.dart';

/// A category or a group of them (`LED-003`).
final class Category {
  const new({
    required this.name,
    required this.kind,
    required this.nature,
    required this.icon,
    required this.colour,
    this.id,
    this.parentId,
    this.nameKey,
    this.system,
    this.isArchived = false,
  });

  /// Null until it is saved.
  final String? id;

  /// Null for a group.
  final String? parentId;

  /// The user's own text once it was renamed.
  final String name;

  /// Set while the category still has the name it came with.
  final String? nameKey;
  final CategoryKind kind;
  final CategoryNature nature;
  final String icon;
  final String colour;

  /// Set when the app itself uses it: it cannot be deleted.
  final SystemCategory? system;
  final bool isArchived;

  /// The user's text, or the shipped name in [language].
  String nameIn(String language) => switch (nameKey) {
    final key? => startingCategoryName(key, language) ?? name,
    null => name,
  };
}

/// Why a category cannot be changed the way it was asked.
enum CategoryProblem {
  /// The app uses it.
  isSystem,

  /// Two levels, no more: a group goes into no other group.
  tooDeep,
  sameCategory,

  /// An expense does not become an income.
  otherKind,
  noName,
}

final class CategoryRefused implements Exception {
  const new(this.problem);

  final CategoryProblem problem;

  @override
  String toString() => 'CategoryRefused: ${problem.name}';
}

final class CategoryRepository {
  const new(this._db);

  final StoreDatabase _db;

  $CategoryTableTable get _categories => _db.categoryTable;

  /// Every category, a group just before its own, in the user's order.
  Stream<List<Category>> watch() => _db.watching({_categories}, all);

  Future<List<Category>> all() async {
    final query = _db.select(_categories)
      ..where((row) => row.deletedAt.isNull())
      ..orderBy([
        (row) => OrderingTerm(expression: row.sortOrder),
        (row) => OrderingTerm(expression: row.id),
      ]);
    final rows = await query.get();
    return [
      for (final group in rows.where((row) => row.parentId == null)) ...[
        _of(group),
        ...rows.where((row) => row.parentId == group.id).map(_of),
      ],
    ];
  }

  /// Creates the category, or changes its name, nature, picture and colour.
  /// The name is the one shown in [language]: a shipped category keeps its
  /// translations as long as it is the same.
  Future<String> save(
    Category category,
    Change change, {
    required String language,
  }) => _db.transaction(() async {
    final name = category.name.trim();
    if (name.isEmpty) throw const CategoryRefused(CategoryProblem.noName);
    final values = CategoryTableCompanion(
      nature: Value(category.nature),
      icon: Value(category.icon),
      colour: Value(category.colour),
      updatedAt: Value(change.at),
    );
    if (category.id case final id?) {
      final before = await _row(id);
      await _change(
        id,
        _of(before).nameIn(language) == name
            ? values
            : values.copyWith(name: Value(name), nameKey: const Value(null)),
      );
      return id;
    }
    final parent = category.parentId;
    var kind = category.kind;
    if (parent != null) {
      final group = await _row(parent);
      if (group.parentId != null) {
        throw const CategoryRefused(CategoryProblem.tooDeep);
      }
      kind = group.kind;
    }
    final id = change.newId();
    await _db
        .into(_categories)
        .insert(
          values.copyWith(
            id: Value(id),
            householdId: Value(await _db.household()),
            createdAt: Value(change.at),
            parentId: Value(parent),
            name: Value(name),
            kind: Value(kind),
            sortOrder: Value(await _next()),
          ),
        );
    return id;
  });

  Future<void> archive(String id, Change change) async {
    if ((await _row(id)).systemKey != null) {
      throw const CategoryRefused(CategoryProblem.isSystem);
    }
    await _change(
      id,
      CategoryTableCompanion(
        archivedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
  }

  Future<void> bringBack(String id, Change change) => _change(
    id,
    CategoryTableCompanion(
      archivedAt: const Value(null),
      updatedAt: Value(change.at),
    ),
  );

  /// Puts the categories in the order of [ids], groups or the categories of
  /// one group.
  Future<void> reorder(List<String> ids, Change change) =>
      _db.transaction(() async {
        for (final (index, id) in ids.indexed) {
          await _change(
            id,
            CategoryTableCompanion(
              sortOrder: Value(index),
              updatedAt: Value(change.at),
            ),
          );
        }
      });

  /// Moves everything of the category [from] to [into] and deletes it, in one
  /// go. The parts of deleted transactions move too, so that an undo never
  /// brings back a category that is gone. [limits] says what holds where both
  /// had one ([BudgetRepository.clashes]).
  Future<void> merge({
    required String from,
    required String into,
    required Change change,
    Map<LineKey, JoinedLimit> limits = const {},
  }) => _db.transaction(() async {
    if (from == into) {
      throw const CategoryRefused(CategoryProblem.sameCategory);
    }
    final (old, kept) = (await _row(from), await _row(into));
    if (old.systemKey != null) {
      throw const CategoryRefused(CategoryProblem.isSystem);
    }
    if (old.kind != kept.kind) {
      throw const CategoryRefused(CategoryProblem.otherKind);
    }
    final children =
        await (_db.select(_categories)..where(
              (row) => row.parentId.equals(from) & row.deletedAt.isNull(),
            ))
            .get();
    if (children.isNotEmpty && kept.parentId != null) {
      throw const CategoryRefused(CategoryProblem.tooDeep);
    }
    // While it is still known what was spent on each.
    await _db.moveLimits(
      from: from,
      into: into,
      change: change,
      chosen: limits,
    );
    for (final child in children) {
      await _change(
        child.id,
        CategoryTableCompanion(
          parentId: Value(into),
          updatedAt: Value(change.at),
        ),
      );
    }
    final series = _db.seriesTable;
    await (_db.update(
      series,
    )..where((row) => row.categoryId.equals(from))).write(
      SeriesTableCompanion(
        categoryId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    final splits = _db.transactionSplitTable;
    // A proposal that was kept is still kept. One that was corrected stays so,
    // even when the two categories become one.
    await (_db.update(splits)..where(
          (row) =>
              row.categoryId.equals(from) & row.proposedCategoryId.equals(from),
        ))
        .write(TransactionSplitTableCompanion(proposedCategoryId: Value(into)));
    await (_db.update(
      splits,
    )..where((row) => row.categoryId.equals(from))).write(
      TransactionSplitTableCompanion(
        categoryId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    await (_db.update(
      _db.receiptLineTable,
    )..where((row) => row.categoryId.equals(from))).write(
      ReceiptLineTableCompanion(
        categoryId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    final payees = _db.payeeTable;
    await (_db.update(
      payees,
    )..where((row) => row.defaultCategoryId.equals(from))).write(
      PayeeTableCompanion(
        defaultCategoryId: Value(into),
        updatedAt: Value(change.at),
      ),
    );
    // A "no" to the one is a "no" to the other.
    final declined = _db.select(payees)
      ..where((row) => row.declinedCategoryIds.isNotNull());
    for (final row in await declined.get()) {
      final ids = readTexts(row.declinedCategoryIds);
      if (!ids.contains(from)) continue;
      await (_db.update(
        payees,
      )..where((other) => other.id.equals(row.id))).write(
        PayeeTableCompanion(
          declinedCategoryIds: Value(
            writeTexts({
              ...ids.difference({from}),
              into,
            }),
          ),
          updatedAt: Value(change.at),
        ),
      );
    }
    await _change(
      from,
      CategoryTableCompanion(
        mergedIntoId: Value(into),
        deletedAt: Value(change.at),
        updatedAt: Value(change.at),
      ),
    );
  });

  Future<CategoryRow> _row(String id) => (_db.select(
    _categories,
  )..where((row) => row.id.equals(id) & row.deletedAt.isNull())).getSingle();

  Future<void> _change(String id, CategoryTableCompanion values) async {
    final query = _db.update(_categories)..where((row) => row.id.equals(id));
    if (await query.write(values) != 1) {
      throw ArgumentError.value(id, 'id', 'no such category');
    }
  }

  Future<int> _next() async {
    final last = _categories.sortOrder.max();
    final row = await (_db.selectOnly(
      _categories,
    )..addColumns([last])).getSingle();
    return (row.read(last) ?? -1) + 1;
  }

  Category _of(CategoryRow row) => Category(
    id: row.id,
    parentId: row.parentId,
    name: row.name,
    nameKey: row.nameKey,
    kind: row.kind,
    nature: row.nature,
    icon: row.icon,
    colour: row.colour,
    system: row.systemKey,
    isArchived: row.archivedAt != null,
  );
}

/// Writes the list a new user starts with, in the language they start with.
Future<void> insertStartingCategories(
  StoreDatabase db, {
  required String household,
  required String language,
  required Change change,
}) => db.batch((batch) {
  var order = 0;
  for (final group in startingCategories) {
    final groupId = change.newId();
    for (final item in [group, ...group.categories]) {
      batch.insert(
        db.categoryTable,
        CategoryRow(
          id: item == group ? groupId : change.newId(),
          householdId: household,
          createdAt: change.at,
          updatedAt: change.at,
          parentId: item == group ? null : groupId,
          name: startingCategoryName(item.key, language)!,
          nameKey: item.key,
          seedKey: item.key,
          kind: group.kind,
          nature: item.nature,
          icon: item.icon ?? group.icon!,
          colour: group.colour,
          sortOrder: order++,
          systemKey: item.system,
        ),
      );
    }
  }
});
