import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fitness_app/services/profile_setup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo({required this.connected});

  final bool connected;

  @override
  Future<bool> get isConnected async => connected;
}

final _user = User(
  id: 'u1',
  name: 'Sam',
  email: 'sam@example.com',
  age: 30,
  gender: Gender.female,
  weight: 60.5,
  height: 170,
  activityLevel: ActivityLevel.active,
  fitnessGoal: FitnessGoal.loseWeight,
  goalReason: 'Food cravings',
  createdAt: DateTime(2026),
);

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() => firestore = FakeFirebaseFirestore());

  Future<Either<Failure, void>> save({required bool connected}) {
    return ProfileSetupService(
      userRepository: UserRepository(
        firestore: firestore,
        networkInfo: _FakeNetworkInfo(connected: connected),
      ),
      nutritionRepository: NutritionRepository(firestore: firestore),
    ).save(
      user: _user,
      targets: (calories: 1800, protein: 180, fat: 40, carbs: 180),
    );
  }

  test('saves the profile and the macro targets', () async {
    expect((await save(connected: true)).isRight(), isTrue);

    final profile = await firestore.doc('users/u1').get();
    expect(profile.data()?['name'], 'Sam');
    final targets = await firestore.doc('userDailyMacroTotals/u1').get();
    expect(
      targets.data(),
      {'calories': 1800, 'protein': 180, 'fat': 40, 'carbs': 180},
    );
  });

  test('reports a failed profile save but still saves the targets', () async {
    expect(
      await save(connected: false),
      const Left<Failure, void>(NetworkFailure()),
    );

    expect((await firestore.doc('users/u1').get()).exists, isFalse);
    expect(
      (await firestore.doc('userDailyMacroTotals/u1').get()).exists,
      isTrue,
    );
  });
}
