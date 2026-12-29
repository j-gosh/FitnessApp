import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fitness_app/data/nutrition/nutrition_entry.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:fitness_app/data/nutrition/recipe.dart';
import 'package:fitness_app/data/nutrition/recipe_component.dart';
import 'package:flutter_test/flutter_test.dart';

final _date = DateTime(2026, 3, 7);

NutritionEntry _entry(String name, MealType mealType) => NutritionEntry(
      id: 'ignored',
      userId: 'u1',
      foodName: name,
      date: _date,
      mealType: mealType,
      quantity: 2,
      calories: 155.9,
      protein: 13,
      carbs: 1,
      fat: 11,
    );

void main() {
  late FakeFirebaseFirestore firestore;
  late NutritionRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = NutritionRepository(firestore: firestore);
  });

  test('entries are stored per meal, user and unpadded date', () async {
    await repository.addNutritionEntry(_entry('Eggs', MealType.breakfast));

    final snapshot = await firestore
        .collection('breakfastItems')
        .doc('u1')
        .collection('2026-3-7')
        .get();
    expect(snapshot.docs.single.data(), {
      'name': 'Eggs',
      'count': 2,
      'calories': 155,
      'protein': 13,
      'carbs': 1,
      'fat': 11,
    });
  });

  test('watchNutritionEntries emits only the requested meal, by name', () async {
    await repository.addNutritionEntry(_entry('Toast', MealType.breakfast));
    await repository.addNutritionEntry(_entry('Eggs', MealType.breakfast));
    await repository.addNutritionEntry(_entry('Soup', MealType.lunch));

    final result = await repository
        .watchNutritionEntries(
          userId: 'u1',
          date: _date,
          mealType: MealType.breakfast,
        )
        .first;

    final entries = result.toNullable()!;
    expect(entries.map((e) => e.foodName), ['Eggs', 'Toast']);
    expect(entries.first.mealType, MealType.breakfast);
    expect(entries.first.quantity, 2.0);
  });

  test('getNutritionEntries returns every meal of the day', () async {
    await repository.addNutritionEntry(_entry('Eggs', MealType.breakfast));
    await repository.addNutritionEntry(_entry('Soup', MealType.lunch));

    final result =
        await repository.getNutritionEntries(userId: 'u1', date: _date);

    expect(
      result.toNullable()!.map((e) => (e.foodName, e.mealType)),
      [('Eggs', MealType.breakfast), ('Soup', MealType.lunch)],
    );
  });

  test('deleteNutritionEntry removes the entry', () async {
    await repository.addNutritionEntry(_entry('Eggs', MealType.breakfast));
    final entries =
        await repository.getNutritionEntries(userId: 'u1', date: _date);

    await repository.deleteNutritionEntry(
      userId: 'u1',
      entryId: entries.toNullable()!.single.id,
      mealType: MealType.breakfast,
      date: _date,
    );

    final left = await repository.getNutritionEntries(userId: 'u1', date: _date);
    expect(left.toNullable(), isEmpty);
  });

  test('updateDailyMacros creates the totals, then updates them', () async {
    Future<void> update(int calories) => repository.updateDailyMacros(
          userId: 'u1',
          date: _date,
          calories: calories,
          protein: 1,
          fat: 2,
          carbs: 3,
        );

    await update(100);
    await update(250);

    final doc = await firestore
        .doc('userDailyMacros/u1/2026-3-7/totals')
        .get();
    expect(doc.data(), {'calories': 250, 'protein': 1, 'fat': 2, 'carbs': 3});
    final watched =
        await repository.watchDailyMacros(userId: 'u1', date: _date).first;
    expect(watched.toNullable(), doc.data());
  });

  test('macro targets round-trip and are null when never set', () async {
    final before = await repository.getMacroTargets('u1');
    expect(before.isRight(), isTrue);
    expect(before.toNullable(), isNull);

    await repository.saveMacroTargets(
      userId: 'u1',
      calories: 2000,
      protein: 150,
      fat: 60,
      carbs: 200,
    );

    final doc = await firestore.doc('userDailyMacroTotals/u1').get();
    expect(doc.exists, isTrue);
    expect((await repository.getMacroTargets('u1')).toNullable(), doc.data());
  });

  test('recipes round-trip under usersData', () async {
    final recipe = Recipe(
      id: 'r1',
      title: 'Omelette',
      description: 'Quick',
      imageUrl: '',
      cookingTime: 10,
      components: const [
        RecipeComponent(name: 'Egg', quantity: '3', calories: 210),
      ],
      steps: const ['Whisk', 'Fry'],
      createdBy: 'u1',
      createdAt: DateTime(2026),
    );

    await repository.addRecipe(recipe);

    final doc = await firestore.doc('usersData/u1/recipes/r1').get();
    expect(doc.exists, isTrue);
    expect((await repository.getRecipes('u1')).toNullable(), [recipe]);

    await repository.deleteRecipe(userId: 'u1', recipeId: 'r1');
    expect((await repository.getRecipes('u1')).toNullable(), isEmpty);
  });
}
