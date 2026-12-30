import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_entry.dart';
import 'package:fitness_app/data/nutrition/nutrition_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/legacy.dart';

// Selected date for the diet tab
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

// Watch meal entries for a specific meal on selected date
final mealEntriesProvider =
    StreamProvider.family<List<NutritionEntry>, MealType>((ref, mealType) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(nutritionRepositoryProvider);
  return repo
      .watchNutritionEntries(userId: user.id, date: date, mealType: mealType)
      .map((either) => either.fold((_) => [], (entries) => entries));
});

// Watch daily consumed macros
final dailyMacrosProvider = StreamProvider<Map<String, int>?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const Stream.empty();
  final date = ref.watch(selectedDateProvider);
  final repo = ref.watch(nutritionRepositoryProvider);
  return repo
      .watchDailyMacros(userId: user.id, date: date)
      .map((either) => either.fold((_) => null, (macros) => macros));
});

// Fetch macro targets
final macroTargetsProvider = FutureProvider<Map<String, int>?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final repo = ref.watch(nutritionRepositoryProvider);
  final result = await repo.getMacroTargets(user.id);
  return result.fold((_) => null, (targets) => targets);
});
