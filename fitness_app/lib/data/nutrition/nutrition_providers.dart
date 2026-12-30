import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'nutrition_providers.g.dart';

@Riverpod(keepAlive: true)
NutritionRepository nutritionRepository(Ref ref) {
  return NutritionRepository(firestore: ref.watch(firestoreProvider));
}
