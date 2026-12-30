import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/services/profile_setup_service.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Ephemeral form state for the profile setup wizard.
class ProfileSetupState {
  const ProfileSetupState({
    this.name = '',
    this.age = 0,
    this.gender,
    this.weightKg = 0.0,
    this.heightCm = 0.0,
    this.activityLevel,
    this.fitnessGoal,
    this.goalReason = '',
    this.isSaving = false,
  });

  final String name;
  final int age;
  final Gender? gender;
  final double weightKg;
  final double heightCm;
  final ActivityLevel? activityLevel;
  final FitnessGoal? fitnessGoal;
  final String goalReason;
  final bool isSaving;

  /// Null until every answer the calculation needs is there.
  MacroTargets? get macroTargets {
    final gender = this.gender;
    final activityLevel = this.activityLevel;
    final fitnessGoal = this.fitnessGoal;
    if (gender == null || activityLevel == null || fitnessGoal == null) {
      return null;
    }
    return const Calculations().macroTargets(
      age: age,
      gender: gender,
      weightKg: weightKg,
      heightCm: heightCm,
      activityLevel: activityLevel,
      goal: fitnessGoal,
    );
  }

  ProfileSetupState copyWith({
    String? name,
    int? age,
    Gender? gender,
    double? weightKg,
    double? heightCm,
    ActivityLevel? activityLevel,
    FitnessGoal? fitnessGoal,
    String? goalReason,
    bool? isSaving,
  }) {
    return ProfileSetupState(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      activityLevel: activityLevel ?? this.activityLevel,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      goalReason: goalReason ?? this.goalReason,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

class ProfileSetupNotifier extends Notifier<ProfileSetupState> {
  @override
  ProfileSetupState build() => const ProfileSetupState();

  void update(ProfileSetupState Function(ProfileSetupState) updater) {
    state = updater(state);
  }

  /// Saves the completed profile together with its macro targets.
  Future<void> save() async {
    final currentUser = ref.read(currentUserProvider);
    final targets = state.macroTargets;
    if (currentUser == null || targets == null) return;

    state = state.copyWith(isSaving: true);
    try {
      await ref.read(profileSetupServiceProvider).save(
            user: currentUser.copyWith(
              name: state.name,
              age: state.age,
              gender: state.gender,
              weight: state.weightKg,
              height: state.heightCm,
              activityLevel: state.activityLevel,
              fitnessGoal: state.fitnessGoal,
              goalReason: state.goalReason,
            ),
            targets: targets,
          );
    } finally {
      state = state.copyWith(isSaving: false);
    }
  }
}

final profileSetupProvider =
    NotifierProvider<ProfileSetupNotifier, ProfileSetupState>(
  ProfileSetupNotifier.new,
);
