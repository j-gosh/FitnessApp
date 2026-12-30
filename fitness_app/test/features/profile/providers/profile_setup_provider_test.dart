import 'dart:async';

import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/features/profile/providers/profile_setup_provider.dart';
import 'package:fitness_app/services/profile_setup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _FakeService extends Fake implements ProfileSetupService {
  final saved = <User>[];
  var result = Completer<Either<Failure, void>>();

  @override
  Future<Either<Failure, void>> save({
    required User user,
    required MacroTargets targets,
  }) {
    saved.add(user);
    return result.future;
  }
}

final _newAccount = User.newAccount(
  id: 'u1',
  email: 'sam@example.com',
  createdAt: DateTime(2026),
);

ProfileSetupState _answers(ProfileSetupState state) => state.copyWith(
      name: ' Sam ',
      age: 30,
      gender: Gender.female,
      weightKg: 60.5,
      heightCm: 170,
      activityLevel: ActivityLevel.active,
      fitnessGoal: FitnessGoal.loseWeight,
      goalReason: 'Food cravings',
    );

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  ({ProviderContainer container, ProfileSetupNotifier notifier}) open({
    User? user,
  }) {
    final container = ProviderContainer.test(
      overrides: [
        currentUserProvider.overrideWithValue(user ?? _newAccount),
        profileSetupServiceProvider.overrideWithValue(service),
      ],
    );
    container.listen(profileSetupProvider, (_, _) {});
    return (
      container: container,
      notifier: container.read(profileSetupProvider.notifier),
    );
  }

  group('page validity', () {
    final complete = _answers(const ProfileSetupState());

    test('basic info needs every field', () {
      expect(complete.isBasicInfoComplete, isTrue);
      expect(complete.copyWith(name: ' ').isBasicInfoComplete, isFalse);
      expect(complete.copyWith(age: 0).isBasicInfoComplete, isFalse);
      expect(complete.copyWith(weightKg: 0).isBasicInfoComplete, isFalse);
      expect(complete.copyWith(heightCm: 0).isBasicInfoComplete, isFalse);
      expect(
        const ProfileSetupState(name: 'Sam', age: 30, weightKg: 60, heightCm: 170)
            .isBasicInfoComplete,
        isFalse,
      );
    });

    test('goal page needs an activity level and a goal', () {
      expect(complete.isGoalComplete, isTrue);
      expect(
        const ProfileSetupState(activityLevel: ActivityLevel.active)
            .isGoalComplete,
        isFalse,
      );
      expect(
        const ProfileSetupState(fitnessGoal: FitnessGoal.loseWeight)
            .isGoalComplete,
        isFalse,
      );
    });

    test('reason must belong to the goal', () {
      expect(complete.isReasonComplete, isTrue);
      expect(
        complete.copyWith(goalReason: 'I am underweight').isReasonComplete,
        isFalse,
      );
    });

    test('there are no targets until every answer is in', () {
      expect(complete.macroTargets, isNotNull);
      expect(complete.copyWith(weightKg: 0).macroTargets, isNull);
      expect(const ProfileSetupState().macroTargets, isNull);
    });
  });

  test('starts from what the profile already has', () {
    final setup = open(
      user: _newAccount.copyWith(
        name: 'Sam',
        age: 41,
        fitnessGoal: FitnessGoal.gainWeight,
      ),
    );

    final state = setup.container.read(profileSetupProvider);
    expect(state.name, 'Sam');
    expect(state.age, 41);
    expect(state.fitnessGoal, FitnessGoal.gainWeight);
    expect(state.gender, isNull);
  });

  test('changing the goal clears the reason, picking it again does not', () {
    final setup = open();
    setup.notifier.update(_answers);

    setup.notifier.setFitnessGoal(FitnessGoal.loseWeight);
    expect(
      setup.container.read(profileSetupProvider).goalReason,
      'Food cravings',
    );

    setup.notifier.setFitnessGoal(FitnessGoal.gainWeight);
    final state = setup.container.read(profileSetupProvider);
    expect(state.fitnessGoal, FitnessGoal.gainWeight);
    expect(state.goalReason, isEmpty);
  });

  test('saves the answers as a complete profile', () async {
    final setup = open();
    setup.notifier.update(_answers);
    service.result.complete(const Right(null));

    await setup.notifier.save();

    final saved = service.saved.single;
    expect(saved.id, 'u1');
    expect(saved.name, 'Sam');
    expect(saved.isProfileComplete, isTrue);
    final state = setup.container.read(profileSetupProvider);
    expect(state.isSaving, isFalse);
    expect(state.error, isNull);
  });

  test('a failed save shows why, and the next edit clears it', () async {
    final setup = open();
    setup.notifier.update(_answers);
    service.result.complete(const Left(NetworkFailure()));

    await setup.notifier.save();

    final state = setup.container.read(profileSetupProvider);
    expect(state.isSaving, isFalse);
    expect(state.error, const NetworkFailure().message);
    expect(state.name, ' Sam ');

    setup.notifier.update((s) => s.copyWith(age: 31));
    expect(setup.container.read(profileSetupProvider).error, isNull);
  });

  test('ignores a second save while one is running', () async {
    final setup = open();
    setup.notifier.update(_answers);

    final first = setup.notifier.save();
    expect(setup.container.read(profileSetupProvider).isSaving, isTrue);
    await setup.notifier.save();
    service.result.complete(const Right(null));
    await first;

    expect(service.saved, hasLength(1));
  });

  test('a save that finishes after the screen closed is ignored', () async {
    final setup = open();
    setup.notifier.update(_answers);

    final saving = setup.notifier.save();
    setup.container.invalidate(profileSetupProvider);
    service.result.complete(const Right(null));

    await expectLater(saving, completes);
  });

  test('does not save incomplete answers', () async {
    final setup = open();

    await setup.notifier.save();

    expect(service.saved, isEmpty);
  });
}
