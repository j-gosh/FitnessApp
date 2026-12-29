import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/workout/exercise.dart';
import 'package:fpdart/fpdart.dart';

/// Workout programs, daily workout history and fitness goals in Firestore.
class WorkoutRepository {
  const WorkoutRepository({required this.firestore});

  final FirebaseFirestore firestore;

  // Workout history

  Future<Either<Failure, List<Exercise>>> getExercises({
    required String userId,
    DateTime? date,
  }) {
    return _guard(() async => _exercisesFrom(await _history(userId).get(), userId));
  }

  Stream<Either<Failure, List<Exercise>>> watchExercises({
    required String userId,
    DateTime? date,
  }) {
    return _history(userId)
        .snapshots()
        .map((snapshot) => Right(_exercisesFrom(snapshot, userId)));
  }

  /// History holds one document per day, so this replaces that day's document.
  Future<Either<Failure, Exercise>> addExercise(Exercise exercise) =>
      _saveExercise(exercise);

  Future<Either<Failure, Exercise>> updateExercise(Exercise exercise) =>
      _saveExercise(exercise);

  Future<Either<Failure, void>> deleteExercise(String exerciseId) async {
    return const Right(null);
  }

  // Workout programs

  Future<Either<Failure, List<Map<String, dynamic>>>> getWorkoutPrograms() {
    return _guard(() async {
      final snapshot = await _programs.get();
      return snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });
  }

  Future<Either<Failure, Map<String, dynamic>>> getWorkoutProgram(
    String programId,
  ) async {
    try {
      final doc = await _programs.doc(programId).get();
      final data = doc.data();
      if (data == null) return const Left(ServerFailure());
      return Right({'id': doc.id, ...data});
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  // Goals

  Future<Either<Failure, Map<String, dynamic>?>> getUserGoals(String userId) {
    return _guard(() async => (await _goals(userId).get()).data());
  }

  Future<Either<Failure, void>> saveUserGoals({
    required String userId,
    required int calorieGoal,
    required double currentWeight,
    required double goalWeight,
  }) {
    return _guard(
      () => _goals(userId).set({
        'calorieGoal': calorieGoal,
        'currentWeight': currentWeight,
        'goalWeight': goalWeight,
      }),
    );
  }

  // Firestore locations

  // Not zero-padded. Existing documents use this format.
  String _dateKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  CollectionReference<Map<String, dynamic>> get _programs =>
      firestore.collection('exercises');

  CollectionReference<Map<String, dynamic>> _history(String userId) =>
      firestore
          .collection('workoutHistory')
          .doc(userId)
          .collection('dailyData');

  DocumentReference<Map<String, dynamic>> _goals(String userId) =>
      firestore.collection('goals').doc(userId);

  // Helpers

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } catch (_) {
      return const Left(ServerFailure());
    }
  }

  Future<Either<Failure, Exercise>> _saveExercise(Exercise exercise) {
    return _guard(() async {
      await _history(exercise.userId).doc(_dateKey(exercise.date)).set({
        'caloriesBurned': exercise.caloriesBurned.toDouble(),
        'currentWeight': exercise.weight ?? 0.0,
      });
      return exercise;
    });
  }

  List<Exercise> _exercisesFrom(
    QuerySnapshot<Map<String, dynamic>> snapshot,
    String userId,
  ) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Exercise(
        id: doc.id,
        userId: userId,
        name: 'Workout',
        type: ExerciseType.other,
        date: DateTime.tryParse(doc.id) ?? DateTime.now(),
        caloriesBurned: (data['caloriesBurned'] as num? ?? 0).toInt(),
        weight: (data['currentWeight'] as num?)?.toDouble(),
      );
    }).toList();
  }
}
