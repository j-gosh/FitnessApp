import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fitness_app/services/profile_setup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo(this._isConnected);

  final Future<bool> Function() _isConnected;

  @override
  Future<bool> get isConnected => _isConnected();
}

class _FailingNutritionRepository extends NutritionRepository {
  const _FailingNutritionRepository({required super.firestore});

  @override
  Future<Either<Failure, void>> saveMacroTargets({
    required String userId,
    required MacroTargets targets,
  }) async =>
      const Left(ServerFailure());
}

class _FailingUserRepository extends UserRepository {
  const _FailingUserRepository({
    required super.firestore,
    required super.networkInfo,
  });

  @override
  Future<Either<Failure, User>> updateUser(User user) async =>
      const Left(AuthFailure('Failed to update profile'));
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

  Future<Either<Failure, void>> save({
    Future<bool> Function()? isConnected,
    bool failTargets = false,
    bool failProfile = false,
  }) {
    final networkInfo = _FakeNetworkInfo(isConnected ?? () async => true);
    return ProfileSetupService(
      userRepository: failProfile
          ? _FailingUserRepository(
              firestore: firestore,
              networkInfo: networkInfo,
            )
          : UserRepository(firestore: firestore, networkInfo: networkInfo),
      nutritionRepository: failTargets
          ? _FailingNutritionRepository(firestore: firestore)
          : NutritionRepository(firestore: firestore),
      networkInfo: networkInfo,
    ).save(
      user: _user,
      targets: (calories: 1800, protein: 180, fat: 40, carbs: 180),
    );
  }

  Future<bool> exists(String path) async =>
      (await firestore.doc(path).get()).exists;

  test('saves the profile and the macro targets', () async {
    expect((await save()).isRight(), isTrue);

    final profile = await firestore.doc('users/u1').get();
    expect(profile.data()?['name'], 'Sam');
    final targets = await firestore.doc('userDailyMacroTotals/u1').get();
    expect(
      targets.data(),
      {'calories': 1800, 'protein': 180, 'fat': 40, 'carbs': 180},
    );
  });

  test('writes nothing when offline', () async {
    expect(
      await save(isConnected: () async => false),
      const Left<Failure, void>(NetworkFailure()),
    );

    expect(await exists('users/u1'), isFalse);
    expect(await exists('userDailyMacroTotals/u1'), isFalse);
  });

  test('leaves the profile incomplete when the targets fail', () async {
    expect(
      await save(failTargets: true),
      const Left<Failure, void>(ServerFailure()),
    );

    expect(await exists('users/u1'), isFalse);
  });

  test('reports a failed profile save', () async {
    expect(
      await save(failProfile: true),
      const Left<Failure, void>(AuthFailure('Failed to update profile')),
    );
  });

  testWidgets('gives up when the server never answers', (tester) async {
    Either<Failure, void>? result;
    unawaited(
      save(isConnected: () => Completer<bool>().future)
          .then((value) => result = value),
    );

    await tester.pump(ProfileSetupService.saveTimeout);

    expect(result, const Left<Failure, void>(NetworkFailure()));
  });
}
