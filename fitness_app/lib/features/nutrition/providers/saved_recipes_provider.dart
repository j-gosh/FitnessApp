import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_providers.dart';
import 'package:fitness_app/data/nutrition/recipe.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final savedRecipesProvider = FutureProvider<List<Recipe>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repo = ref.watch(nutritionRepositoryProvider);
  final result = await repo.getRecipes(user.id);
  return result.fold((_) => [], (recipes) => recipes);
});
