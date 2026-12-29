import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/workout/workout_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepository(firestore: ref.watch(firestoreProvider));
});
