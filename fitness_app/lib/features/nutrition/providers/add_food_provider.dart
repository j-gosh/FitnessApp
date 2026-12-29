import 'package:fitness_app/data/nutrition/nutrition_entry.dart';
import 'package:fitness_app/data/nutrition/nutrition_providers.dart';
import 'package:fitness_app/features/nutrition/providers/diet_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:uuid/uuid.dart';

// Food search results
final foodSearchProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, query) async {
  if (query.isEmpty) return [];
  final repo = ref.watch(nutritionRepositoryProvider);
  final result = await repo.searchFood(query);
  return result.fold((_) => [], (results) => results);
});

class AddFoodNotifier extends Notifier<void> {
  @override
  void build() {}

  /// Saves [product] as a meal entry and adds it to the day's macro totals.
  Future<void> add({
    required Map<String, dynamic> product,
    required double servings,
    required MealType mealType,
    required DateTime date,
    required String userId,
  }) async {
    final calories = (product['calories'] as num).toDouble() * servings;
    final protein = (product['protein'] as num).toDouble() * servings;
    final fat = (product['fat'] as num).toDouble() * servings;
    final carbs = (product['carbs'] as num).toDouble() * servings;

    final repo = ref.read(nutritionRepositoryProvider);
    await repo.addNutritionEntry(NutritionEntry(
      id: const Uuid().v4(),
      userId: userId,
      foodName: product['name'] as String? ?? '',
      date: date,
      mealType: mealType,
      quantity: servings,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      imageUrl: product['imageUrl'] as String?,
    ));

    final totals = ref.read(dailyMacrosProvider).valueOrNull;
    await repo.updateDailyMacros(
      userId: userId,
      date: date,
      calories: (totals?['calories'] ?? 0) + calories.round(),
      protein: (totals?['protein'] ?? 0) + protein.round(),
      fat: (totals?['fat'] ?? 0) + fat.round(),
      carbs: (totals?['carbs'] ?? 0) + carbs.round(),
    );
  }
}

final addFoodProvider =
    NotifierProvider<AddFoodNotifier, void>(AddFoodNotifier.new);
