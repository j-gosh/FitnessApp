import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepository(firestore: ref.watch(firestoreProvider));
});
