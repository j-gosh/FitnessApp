import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/nutrition/nutrition_entry.dart';
import 'package:fitness_app/data/nutrition/recipe.dart';
import 'package:fitness_app/data/nutrition/recipe_component.dart';
import 'package:fpdart/fpdart.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:uuid/uuid.dart';

/// Meal entries, daily macros, macro targets and recipes in Firestore, plus
/// food search through OpenFoodFacts.
class NutritionRepository {
  const NutritionRepository({required this.firestore});

  final FirebaseFirestore firestore;

  // Meal entries

  Future<Either<Failure, List<NutritionEntry>>> getNutritionEntries({
    required String userId,
    required DateTime date,
  }) {
    return _guard(() async {
      final meals = await Future.wait(
        MealType.values.map(
          (meal) => _mealItems(userId, date, meal).orderBy('name').get(),
        ),
      );
      return [
        for (final (i, snapshot) in meals.indexed)
          ..._entriesFrom(snapshot, userId, date, MealType.values[i]),
      ];
    });
  }

  Stream<Either<Failure, List<NutritionEntry>>> watchNutritionEntries({
    required String userId,
    required DateTime date,
    required MealType mealType,
  }) {
    return _mealItems(userId, date, mealType)
        .orderBy('name')
        .snapshots()
        .map((snapshot) => Right(_entriesFrom(snapshot, userId, date, mealType)));
  }

  Future<Either<Failure, void>> addNutritionEntry(NutritionEntry entry) {
    return _guard(
      () => _mealItems(entry.userId, entry.date, entry.mealType)
          .doc()
          .set(entry.toFirestore()),
    );
  }

  Future<Either<Failure, void>> deleteNutritionEntry({
    required String userId,
    required String entryId,
    required MealType mealType,
    required DateTime date,
  }) {
    return _guard(
      () => _mealItems(userId, date, mealType).doc(entryId).delete(),
    );
  }

  // Daily macro totals (consumed on one day)

  Stream<Either<Failure, Map<String, int>?>> watchDailyMacros({
    required String userId,
    required DateTime date,
  }) {
    return _dailyTotals(userId, date)
        .snapshots()
        .map((doc) => Right(_macrosFrom(doc.data())));
  }

  /// Creates the day's totals or replaces them.
  Future<Either<Failure, void>> saveDailyMacros({
    required String userId,
    required DateTime date,
    required int calories,
    required int protein,
    required int fat,
    required int carbs,
  }) {
    return _guard(
      () => _dailyTotals(userId, date).set({
        'calories': calories,
        'protein': protein,
        'fat': fat,
        'carbs': carbs,
      }),
    );
  }

  /// Updates the day's totals, creating them if they don't exist yet.
  Future<Either<Failure, void>> updateDailyMacros({
    required String userId,
    required DateTime date,
    required int calories,
    required int protein,
    required int fat,
    required int carbs,
  }) async {
    try {
      await _dailyTotals(userId, date).update({
        'calories': calories,
        'protein': protein,
        'fat': fat,
        'carbs': carbs,
      });
      return const Right(null);
    } catch (_) {
      return saveDailyMacros(
        userId: userId,
        date: date,
        calories: calories,
        protein: protein,
        fat: fat,
        carbs: carbs,
      );
    }
  }

  // Macro targets (calculated from the user's profile)

  Future<Either<Failure, Map<String, int>?>> getMacroTargets(String userId) {
    return _guard(
      () async => _macrosFrom((await _macroTargets(userId).get()).data()),
    );
  }

  Future<Either<Failure, void>> saveMacroTargets({
    required String userId,
    required MacroTargets targets,
  }) {
    return _guard(
      () => _macroTargets(userId).set({
        'calories': targets.calories,
        'protein': targets.protein,
        'fat': targets.fat,
        'carbs': targets.carbs,
      }),
    );
  }

  // Recipes

  Future<Either<Failure, List<Recipe>>> getRecipes(String userId) {
    return _guard(() async {
      final snapshot = await _recipes(userId).get();
      return snapshot.docs
          .map((doc) => _recipeFromFirestore(doc.id, doc.data()))
          .toList();
    });
  }

  Future<Either<Failure, void>> addRecipe(Recipe recipe) {
    return _guard(
      () => _recipes(recipe.createdBy)
          .doc(recipe.id)
          .set(_recipeToFirestore(recipe)),
    );
  }

  Future<Either<Failure, void>> deleteRecipe({
    required String userId,
    required String recipeId,
  }) {
    return _guard(() => _recipes(userId).doc(recipeId).delete());
  }

  // Food search (OpenFoodFacts)

  Future<Either<Failure, List<Map<String, dynamic>>>> searchFood(String query) {
    return _guard(() async {
      const user = User(userId: '', password: '');
      final config = ProductSearchQueryConfiguration(
        parametersList: [SearchTerms(terms: [query])],
        version: ProductQueryVersion.v3,
        country: OpenFoodFactsCountry.USA,
        language: OpenFoodFactsLanguage.ENGLISH,
      );
      final result = await OpenFoodAPIClient.searchProducts(user, config);
      return (result.products ?? [])
          .map((p) => {
                'id': p.barcode ?? const Uuid().v4(),
                'name': p.productName ?? '',
                'calories': p.nutriments?.getValue(Nutrient.energyKCal, PerSize.serving) ?? 0.0,
                'protein': p.nutriments?.getValue(Nutrient.proteins, PerSize.serving) ?? 0.0,
                'fat': p.nutriments?.getValue(Nutrient.fat, PerSize.serving) ?? 0.0,
                'carbs': p.nutriments?.getValue(Nutrient.carbohydrates, PerSize.serving) ?? 0.0,
                'imageUrl': p.imageFrontUrl ?? '',
                'servingSize': p.servingSize ?? '',
                'product': p,
              })
          .toList();
    });
  }

  // Firestore locations

  // Not zero-padded. Existing documents use this format.
  String _dateKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  CollectionReference<Map<String, dynamic>> _mealItems(
    String userId,
    DateTime date,
    MealType mealType,
  ) =>
      firestore
          .collection('${mealType.name}Items')
          .doc(userId)
          .collection(_dateKey(date));

  DocumentReference<Map<String, dynamic>> _dailyTotals(
    String userId,
    DateTime date,
  ) =>
      firestore
          .collection('userDailyMacros')
          .doc(userId)
          .collection(_dateKey(date))
          .doc('totals');

  DocumentReference<Map<String, dynamic>> _macroTargets(String userId) =>
      firestore.collection('userDailyMacroTotals').doc(userId);

  CollectionReference<Map<String, dynamic>> _recipes(String userId) =>
      firestore.collection('usersData').doc(userId).collection('recipes');

  // Mapping

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  List<NutritionEntry> _entriesFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    String userId,
    DateTime date,
    MealType mealType,
  ) {
    return snapshot.docs
        .map((doc) => NutritionEntry.fromFirestore(
              doc.data(),
              id: doc.id,
              userId: userId,
              date: date,
              mealType: mealType,
            ))
        .toList();
  }

  Map<String, int>? _macrosFrom(Map<String, dynamic>? data) {
    if (data == null) return null;
    return {
      for (final key in const ['calories', 'protein', 'fat', 'carbs'])
        key: (data[key] as num? ?? 0).toInt(),
    };
  }

  Recipe _recipeFromFirestore(String id, Map<String, dynamic> data) {
    final componentsList = (data['components'] as List<dynamic>? ?? [])
        .map((c) => RecipeComponent(
              name: c['name'] as String? ?? '',
              quantity: c['quantity'] as String? ?? '',
              calories: (c['calories'] as num?)?.toDouble(),
              protein: (c['protein'] as num?)?.toDouble(),
              carbs: (c['carbs'] as num?)?.toDouble(),
              fat: (c['fat'] as num?)?.toDouble(),
            ))
        .toList();

    return Recipe(
      id: id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      cookingTime: (data['cookingTime'] as num? ?? 0).toInt(),
      components: componentsList,
      steps: (data['steps'] as List<dynamic>? ?? []).cast<String>(),
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: data['createdAt'] != null
          ? DateTime.tryParse(data['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> _recipeToFirestore(Recipe recipe) {
    return {
      'title': recipe.title,
      'description': recipe.description,
      'imageUrl': recipe.imageUrl,
      'cookingTime': recipe.cookingTime,
      'components': recipe.components
          .map((c) => {
                'name': c.name,
                'quantity': c.quantity,
                'calories': c.calories,
                'protein': c.protein,
                'carbs': c.carbs,
                'fat': c.fat,
              })
          .toList(),
      'steps': recipe.steps,
      'createdBy': recipe.createdBy,
      'createdAt': recipe.createdAt.toIso8601String(),
    };
  }
}
