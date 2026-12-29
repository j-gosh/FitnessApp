import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/health/health_providers.dart';
import 'package:fitness_app/data/workout/exercise.dart';
import 'package:fitness_app/data/workout/workout_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final userGoalsProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final result = await ref.watch(workoutRepositoryProvider).getUserGoals(user.id);
  return result.fold((failure) => throw Exception('$failure'), (goals) => goals);
});

final exerciseHistoryProvider = FutureProvider<List<Exercise>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final result =
      await ref.watch(workoutRepositoryProvider).getExercises(userId: user.id);
  return result.fold(
    (failure) => throw Exception('$failure'),
    (exercises) => exercises,
  );
});

// Disposed with the tab, so the count refreshes each time it's opened.
final recentStepsProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(healthRepositoryProvider).getRecentSteps();
});
