import 'dart:io';

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:crumb_trail/data/recipe_import.dart';
import 'package:crumb_trail/domain/import_builder.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/domain/recipe_parser.dart';
import 'package:crumb_trail/domain/step_text.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

String fmt(double a, String u) {
  final n = a == a.roundToDouble()
      ? a.toInt().toString()
      : a.toStringAsFixed(1);
  return '$n $u';
}

/// Takes a current database back to schema 8.
void _dropPlanTables(sqlite.Database raw) {
  for (final t in [
    'schedule_eat',
    'schedule_make',
    'plan_run',
    'plan_item_day',
    'plan_item',
    'meal_plan',
  ]) {
    raw.execute('DROP TABLE $t');
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final oats = File('test/fixtures/biscoff_oats.txt').readAsStringSync();
  late AppDatabase db;
  late RecipeImporter importer;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    importer = RecipeImporter(db);
  });
  tearDown(() => db.close());

  Future<ResolvedRecipe> resolvedHead(int recipeId) async =>
      db.versionDao.resolve((await db.versionDao.mainHead(recipeId))!.id);

  test(
    'pasted recipe becomes a master with sections, units and linked steps',
    () async {
      final ctx = await importer.context();
      final parsed = RecipeParser.parse(oats);
      final id = await importer.save(ctx, parsed, relative: true);

      final recipe = await db.recipeDao.recipe(id);
      expect(recipe.name, 'Biscoff Cheesecake Overnight Oats (Chia)');
      expect(recipe.description, startsWith('Rolled oats with chia'));
      final head = (await db.versionDao.mainHead(id))!;
      expect(head.message, startsWith('The oat base is now about 64%'));

      final r = await resolvedHead(id);
      expect(r.lines, hasLength(12));
      expect(r.sections, ['oat base', 'cream layer', 'main']);
      final yoghurts = r.lines
          .where((l) => l.ingredientName == 'Greek yoghurt')
          .toList();
      expect(yoghurts.map((l) => l.section), ['oat base', 'cream layer']);
      expect(
        yoghurts.first.ingredientId,
        yoghurts.last.ingredientId,
        reason: 'one catalogue entry',
      );
      expect(
        r.lines.firstWhere((l) => l.ingredientName == 'Cinnamon').unit,
        'tsp',
      );
      expect(
        r.lines.firstWhere((l) => l.ingredientName == 'Salt').unit,
        'pinch',
      );

      expect(
        StepText.render(r.steps.first.text, r, fmt),
        startsWith(
          'In a bowl, stir together 32 g rolled oats, 85 g Greek yoghurt (oat base), 65 ml milk',
        ),
      );
      expect(
        StepText.render(r.steps[3].text, r, fmt),
        startsWith(
          'Mix 55 g Greek yoghurt (cream layer) with 1 tsp maple syrup (cream layer)',
        ),
      );
    },
  );

  test('linked step amounts follow a variation', () async {
    final id = await importer.save(
      await importer.context(),
      RecipeParser.parse(oats),
      relative: true,
    );
    final v = await db.recipeDao.createVariation(
      parentRecipeId: id,
      name: 'Big oats',
    );
    final base = await resolvedHead(id);
    final oatsLine = base.lines.first;
    await db.versionDao.saveEdit(
      branchId: (await db.recipeDao.recipe(v)).mainBranchId!,
      lines: [
        VersionLine(
          position: 0,
          section: oatsLine.section,
          ingredientId: oatsLine.ingredientId,
          ingredientName: 'Rolled oats',
          op: Op.adjust,
          relativePct: 50,
        ),
      ],
      steps: const [],
    );
    final r = await resolvedHead(v);
    expect(
      StepText.render(r.steps.first.text, r, fmt),
      contains('48 g rolled oats'),
    );
  });

  test(
    'pasting into a master makes a new version and keeps step keys',
    () async {
      final id = await importer.save(
        await importer.context(),
        RecipeParser.parse(oats),
        relative: true,
      );
      final before = await db.versionDao.loadVersion(
        (await db.versionDao.mainHead(id))!.id,
      );

      final edited = oats
          .replaceAll('32 g rolled oats', '40 g rolled oats')
          .replaceFirst(
            '7. Pour the melted Biscoff',
            '7. Sprinkle with sea salt.\n8. Pour the melted Biscoff',
          )
          .replaceFirst('8. Refrigerate', '9. Refrigerate');
      final ctx = await importer.context(recipeId: id);
      await importer.save(ctx, RecipeParser.parse(edited), relative: true);

      final after = await db.versionDao.loadVersion(
        (await db.versionDao.mainHead(id))!.id,
      );
      expect(after.number, 2);
      expect(after.lines.first.amount, 40);
      expect(after.steps, hasLength(9));
      // Unchanged steps keep their keys; the new one gets a fresh key.
      expect(after.steps.first.stepKey, before.steps.first.stepKey);
      expect(after.steps.last.stepKey, before.steps.last.stepKey);
      expect(
        before.steps.map((s) => s.stepKey),
        isNot(contains(after.steps[6].stepKey)),
      );
    },
  );

  test(
    'pasting into a variation stores the differences as overrides',
    () async {
      final master = await importer.save(
        await importer.context(),
        RecipeParser.parse(oats),
        relative: true,
      );
      final v = await db.recipeDao.createVariation(
        parentRecipeId: master,
        name: 'Lighter',
      );

      final edited = oats
          .replaceAll('32 g rolled oats', '16 g rolled oats') // −50%
          .replaceAll('• 5 g coconut oil\n', '')
          .replaceAll(' and 5 g coconut oil', '')
          .replaceAll(
            '• 20 g Biscoff spread',
            '• 20 g Biscoff spread\n• 10 g dark chocolate',
          )
          .replaceFirst(
            '2. Leave it for 5 minutes',
            '2. Leave it for 10 minutes',
          );

      for (final relative in [true, false]) {
        final ctx = await importer.context(recipeId: v);
        final preview = RecipeImporter.preview(
          ctx,
          RecipeParser.parse(edited),
          relative: relative,
        );
        final ops = {for (final l in preview.lines) l.ingredientName: l.op};
        expect(ops['Rolled oats'], relative ? Op.adjust : Op.set);
        expect(ops['Coconut oil'], Op.remove);
        expect(ops['Dark chocolate'], Op.add);
        expect(
          ops.containsKey('Milk'),
          isFalse,
          reason: 'unchanged lines are inherited',
        );
        expect(
          preview.steps.where((s) => s.op == StepOp.replace),
          hasLength(2),
        ); // step 2 and step 6
      }

      final ctx = await importer.context(recipeId: v);
      await importer.save(ctx, RecipeParser.parse(edited), relative: true);
      final r = await resolvedHead(v);
      expect(
        r.lines.firstWhere((l) => l.ingredientName == 'Rolled oats').amount,
        closeTo(16, 1e-6),
      );
      expect(r.lines.any((l) => l.ingredientName == 'Coconut oil'), isFalse);
      expect(r.warnings, isEmpty);
      expect(r.steps[1].text, contains('10 minutes'));
      expect(r.steps, hasLength(8));
    },
  );

  test(
    'step alignment pairs rewordings, keeps matches, inserts and deletes',
    () {
      final ops = alignSteps(
        ['a', 'b', 'c', 'd'],
        ['a', 'B', 'c', 'x', 'd', 'e'],
      );
      expect(ops.map((o) => o.kind), [
        AlignKind.keep,
        AlignKind.replace,
        AlignKind.keep,
        AlignKind.insert,
        AlignKind.keep,
        AlignKind.insert,
      ]);
      expect(alignSteps(['a', 'b'], ['b']).map((o) => o.kind), [
        AlignKind.delete,
        AlignKind.keep,
      ]);
    },
  );

  test('a schema 1 database is upgraded with the description column', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    // Build a schema-1 file: create the current schema, drop the new column,
    // and mark it as version 1.
    final fresh = AppDatabase(NativeDatabase(File(path)));
    await fresh.recipeDao.createMaster(name: 'Old');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('DROP TABLE recipe_tag');
    raw.execute('DROP TABLE recipe_tag_name');
    raw.execute('ALTER TABLE recipe DROP COLUMN category');
    raw.execute('DROP TABLE idea_tag');
    raw.execute('DROP TABLE idea');
    raw.execute('ALTER TABLE recipe DROP COLUMN description');
    raw.execute('ALTER TABLE recipe DROP COLUMN calories');
    raw.execute('ALTER TABLE recipe DROP COLUMN protein');
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 1');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final r = (await upgraded.recipeDao.allRecipes()).single;
    expect(r.name, 'Old');
    expect(r.description, isNull);
    await upgraded.recipeDao.setDescription(r.id, 'Now with a description');
    expect(
      (await upgraded.recipeDao.recipe(r.id)).description,
      'Now with a description',
    );
    await upgraded.close();
  });

  test('a schema 2 database is upgraded with calories and protein', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    await fresh.recipeDao.createMaster(name: 'Old', description: 'Kept');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('DROP TABLE recipe_tag');
    raw.execute('DROP TABLE recipe_tag_name');
    raw.execute('ALTER TABLE recipe DROP COLUMN category');
    raw.execute('DROP TABLE idea_tag');
    raw.execute('DROP TABLE idea');
    raw.execute('ALTER TABLE recipe DROP COLUMN calories');
    raw.execute('ALTER TABLE recipe DROP COLUMN protein');
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 2');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final r = (await upgraded.recipeDao.allRecipes()).single;
    expect((r.description, r.calories, r.protein), ('Kept', null, null));
    await upgraded.recipeDao.setNutrition(r.id, calories: 420, protein: 32.5);
    final after = await upgraded.recipeDao.recipe(r.id);
    expect((after.calories, after.protein), (420, 32.5));
    await upgraded.close();
  });

  test('a schema 3 database is upgraded with the idea tables', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    await fresh.recipeDao.createMaster(name: 'Old');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('DROP TABLE recipe_tag');
    raw.execute('DROP TABLE recipe_tag_name');
    raw.execute('ALTER TABLE recipe DROP COLUMN category');
    raw.execute('DROP TABLE idea_tag');
    raw.execute('DROP TABLE idea');
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 3');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    expect((await upgraded.recipeDao.allRecipes()).single.name, 'Old');
    final id = await upgraded.ideaDao.addIdea(name: 'Ramen', tags: ['Meal']);
    expect((await upgraded.ideaDao.idea(id)).tags, ['Meal']);
    await upgraded.close();
  });

  test('a schema 4 database is upgraded with categories and tags', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    await fresh.recipeDao.createMaster(name: 'Old');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('DROP TABLE recipe_tag');
    raw.execute('DROP TABLE recipe_tag_name');
    raw.execute('ALTER TABLE recipe DROP COLUMN category');
    raw.execute('ALTER TABLE idea DROP COLUMN link');
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 4');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final old = (await upgraded.recipeDao.allRecipes()).single;
    expect((old.name, old.category), ('Old', null));
    final tag = await upgraded.tagDao.addTag('Coffee');
    await upgraded.tagDao.setLabels(old.id, tagIds: [tag]);
    expect(await upgraded.tagDao.tagNamesByRecipe(), {
      old.id: ['Coffee'],
    });
    await upgraded.close();
  });

  test('a schema 5 database is upgraded with idea links', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final id = await fresh.ideaDao.addIdea(name: 'Ramen', notes: 'Kept');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('ALTER TABLE idea DROP COLUMN link');
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 5');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final old = (await upgraded.ideaDao.idea(id)).row;
    expect((old.notes, old.link), ('Kept', null));
    await upgraded.ideaDao.updateIdea(
      id,
      name: 'Ramen',
      link: 'https://example.com',
      tags: [],
    );
    expect((await upgraded.ideaDao.idea(id)).row.link, 'https://example.com');
    await upgraded.close();
  });

  test('a schema 6 database is upgraded with favourites', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final id = await fresh.recipeDao.createMaster(name: 'Toast');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN favourite');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 6');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    expect((await upgraded.recipeDao.recipe(id)).favourite, isFalse);
    await upgraded.recipeDao.setFavourite(id, true);
    expect((await upgraded.recipeDao.recipe(id)).favourite, isTrue);
    await upgraded.close();
  });

  test('a schema 8 database is upgraded with source links', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final id = await fresh.recipeDao.createMaster(name: 'Toast');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 8');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final old = await upgraded.recipeDao.recipe(id);
    expect(old.name, 'Toast');
    expect(old.sourceLink, isNull);
    await upgraded.recipeDao.setSourceLink(id, 'https://example.com');
    expect(
      (await upgraded.recipeDao.recipe(id)).sourceLink,
      'https://example.com',
    );
    await upgraded.close();
  });

  test('a schema 7 database is upgraded with rejected updates', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final master = await fresh.recipeDao.createMaster(name: 'Toast');
    final child = await fresh.recipeDao.createVariation(
      parentRecipeId: master,
      name: 'Garlic toast',
    );
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('ALTER TABLE recipe DROP COLUMN rejected_parent_version_id');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 7');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    expect(
      (await upgraded.recipeDao.recipe(child)).rejectedParentVersionId,
      isNull,
    );
    final mainBranch = (await upgraded.recipeDao.recipe(master)).mainBranchId!;
    await upgraded.versionDao.saveEdit(
      branchId: mainBranch,
      lines: const [],
      steps: const [],
    );
    expect(await upgraded.versionDao.behindInfo(child), isNotNull);
    await upgraded.versionDao.rejectParentUpdate(child);
    expect(await upgraded.versionDao.behindInfo(child), isNull);
    await upgraded.close();
  });

  test('a schema 8 database is upgraded with the meal plan tables', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final id = await fresh.recipeDao.createMaster(name: 'Oats');
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    _dropPlanTables(raw);
    raw.execute('PRAGMA user_version = 8');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    expect((await upgraded.recipeDao.recipe(id)).name, 'Oats');
    await upgraded.planDao.savePlan(
      MealPlan(
        name: 'Prep',
        weeks: 1,
        items: [
          PlanItem(
            recipeId: id,
            meal: Meal.breakfast,
            days: const [1],
            servings: 1,
          ),
        ],
      ),
    );
    expect((await upgraded.planDao.plans()).single.plan.items, hasLength(1));
    await upgraded.close();
  });

  test('an early meal plan database (9) keeps its schedule', () async {
    final dir = await Directory.systemTemp.createTemp('crumb_mig');
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/old.sqlite';
    final fresh = AppDatabase(NativeDatabase(File(path)));
    final id = await fresh.recipeDao.createMaster(name: 'Oats');
    final item = PlanItem(
      recipeId: id,
      meal: Meal.breakfast,
      days: const [1, 3],
      makeDay: 0,
      servings: 2,
    );
    final plan = await fresh.planDao.savePlan(
      MealPlan(name: 'Prep', weeks: 1, items: [item]),
    );
    final sunday = dayOf(DateTime(2027, 1, 3));
    await fresh.planDao.apply(
      plan,
      startDay: sunday,
      repeats: false,
      today: sunday,
    );
    await fresh.close();
    final raw = sqlite.sqlite3.open(path);
    // Schema 9 did not allow a make without a plan.
    final sql =
        raw
                .select(
                  "SELECT sql FROM sqlite_master WHERE name = 'schedule_make'",
                )
                .single['sql']
            as String;
    final old = sql
        .replaceFirst('"run_id" INTEGER NULL', '"run_id" INTEGER NOT NULL')
        .replaceFirst('"schedule_make"', '"old_make"');
    expect(old, contains('"run_id" INTEGER NOT NULL'));
    raw.execute('PRAGMA foreign_keys = OFF');
    raw.execute('PRAGMA legacy_alter_table = ON');
    raw.execute(old);
    raw.execute('INSERT INTO old_make SELECT * FROM schedule_make');
    raw.execute('DROP TABLE schedule_make');
    raw.execute('ALTER TABLE old_make RENAME TO schedule_make');
    raw.execute('CREATE INDEX idx_schedule_make_run ON schedule_make (run_id)');
    raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
    raw.execute('PRAGMA user_version = 9');
    raw.close();

    final upgraded = AppDatabase(NativeDatabase(File(path)));
    final kept = (await upgraded.planDao.schedule()).single;
    expect((kept.row.day, kept.row.runId, kept.eats.length), (sunday, 1, 2));
    await upgraded.planDao.addMeal(
      PlanItem(recipeId: id, meal: Meal.snack, days: [sunday], servings: 1),
      today: sunday,
    );
    expect(await upgraded.planDao.schedule(), hasLength(2));
    await upgraded.recipeDao.setSourceLink(id, 'https://example.com');
    await upgraded.close();
  });

  // Version 9 meant source links in one build and meal plans in another, and
  // 10 meal plans with one-offs; each is completed to the current schema.
  for (final (version, lacks) in [(9, 'meal plans'), (10, 'source links')]) {
    test('a schema $version database without $lacks gets them', () async {
      final dir = await Directory.systemTemp.createTemp('crumb_mig');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/old.sqlite';
      final fresh = AppDatabase(NativeDatabase(File(path)));
      final id = await fresh.recipeDao.createMaster(name: 'Toast');
      final meal = PlanItem(
        recipeId: id,
        meal: Meal.snack,
        days: const [20],
        servings: 1,
      );
      if (version == 9) {
        await fresh.recipeDao.setSourceLink(id, 'https://example.com');
      } else {
        await fresh.planDao.addMeal(meal, today: 20);
      }
      await fresh.close();
      final raw = sqlite.sqlite3.open(path);
      if (version == 9) {
        _dropPlanTables(raw);
      } else {
        raw.execute('ALTER TABLE recipe DROP COLUMN source_link');
      }
      raw.execute('PRAGMA user_version = $version');
      raw.close();

      final upgraded = AppDatabase(NativeDatabase(File(path)));
      if (version == 9) {
        expect(
          (await upgraded.recipeDao.recipe(id)).sourceLink,
          'https://example.com',
        );
        await upgraded.planDao.addMeal(meal, today: 20);
      } else {
        await upgraded.recipeDao.setSourceLink(id, 'https://example.com');
      }
      expect(await upgraded.planDao.schedule(), hasLength(1));
      await upgraded.close();
    });
  }

  test(
    'pasted nutrition is saved on a new recipe and merged on update',
    () async {
      final id = await importer.save(
        await importer.context(),
        RecipeParser.parse('''
Porridge
Per serving: 350 kcal, 12 g protein

Ingredients
- 50 g oats
- 200 ml milk

Method
1. Cook the oats in the milk.
'''),
        relative: false,
      );
      var r = await db.recipeDao.recipe(id);
      expect((r.description, r.calories, r.protein), (null, 350, 12.0));

      // A new version that states only protein keeps the calories.
      await importer.save(
        await importer.context(recipeId: id),
        RecipeParser.parse('''
Porridge
Protein: 15g

Ingredients
- 60 g oats
- 200 ml milk

Method
1. Cook the oats in the milk.
'''),
        relative: false,
      );
      r = await db.recipeDao.recipe(id);
      expect((r.calories, r.protein), (350, 15.0));
    },
  );
}
