import 'package:fitness_app/data/workout/workout_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final workoutProgramsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(workoutRepositoryProvider);
  final result = await repo.getWorkoutPrograms();
  return result.fold((_) => [], (programs) => programs);
});

final workoutProgramProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, category) async {
  final repo = ref.watch(workoutRepositoryProvider);
  final result = await repo.getWorkoutProgram(category);
  return result.fold((_) => null, (program) => program);
});
