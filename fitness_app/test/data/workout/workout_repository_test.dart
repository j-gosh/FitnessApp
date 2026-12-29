import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fitness_app/data/workout/exercise.dart';
import 'package:fitness_app/data/workout/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late WorkoutRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = WorkoutRepository(firestore: firestore);
  });

  test('a workout is stored under its unpadded date and read back', () async {
    await repository.addExercise(
      Exercise(
        id: 'ignored',
        userId: 'u1',
        name: 'Run',
        type: ExerciseType.cardio,
        date: DateTime(2026, 3, 7),
        caloriesBurned: 300,
        weight: 70.5,
      ),
    );

    final doc =
        await firestore.doc('workoutHistory/u1/dailyData/2026-3-7').get();
    expect(doc.data(), {'caloriesBurned': 300.0, 'currentWeight': 70.5});

    final history = await repository.getExercises(userId: 'u1');
    final exercise = history.toNullable()!.single;
    expect(exercise.id, '2026-3-7');
    expect(exercise.caloriesBurned, 300);
    expect(exercise.weight, 70.5);
  });

  test('programs come from the exercises collection with their id', () async {
    await firestore.doc('exercises/cardio').set({'title': 'Cardio'});

    const expected = {'id': 'cardio', 'title': 'Cardio'};
    expect((await repository.getWorkoutPrograms()).toNullable(), [expected]);
    expect(
      (await repository.getWorkoutProgram('cardio')).toNullable(),
      expected,
    );
    expect((await repository.getWorkoutProgram('missing')).isLeft(), isTrue);
  });

  test('goals round-trip and are null when never set', () async {
    final before = await repository.getUserGoals('u1');
    expect(before.isRight(), isTrue);
    expect(before.toNullable(), isNull);

    await repository.saveUserGoals(
      userId: 'u1',
      calorieGoal: 500,
      currentWeight: 70,
      goalWeight: 65,
    );

    final doc = await firestore.doc('goals/u1').get();
    expect(doc.data(), {
      'calorieGoal': 500,
      'currentWeight': 70.0,
      'goalWeight': 65.0,
    });
    expect((await repository.getUserGoals('u1')).toNullable(), doc.data());
  });
}
