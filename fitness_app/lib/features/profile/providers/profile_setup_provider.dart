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
    this.error,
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

  /// Why the last save failed.
  final String? error;

  bool get isBasicInfoComplete =>
      name.trim().isNotEmpty &&
      gender != null &&
      age > 0 &&
      weightKg > 0 &&
      heightCm > 0;

  bool get isGoalComplete => activityLevel != null && fitnessGoal != null;

  bool get isReasonComplete =>
      fitnessGoal?.reasons.contains(goalReason) ?? false;

  /// Null until every answer the calculation needs is there.
  MacroTargets? get macroTargets {
    final gender = this.gender;
    final activityLevel = this.activityLevel;
    final fitnessGoal = this.fitnessGoal;
    if (!isBasicInfoComplete ||
        gender == null ||
        activityLevel == null ||
        fitnessGoal == null) {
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

  /// Keeps every field that isn't passed, except [error], which is cleared.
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
    String? error,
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
      error: error,
    );
  }
}

class ProfileSetupNotifier extends Notifier<ProfileSetupState> {
  /// Starts from what the profile already has, for accounts that were created
  /// but never finished setup.
  @override
  ProfileSetupState build() {
    final user = ref.read(currentUserProvider);
    if (user == null) return const ProfileSetupState();
    return ProfileSetupState(
      name: user.name,
      age: user.age,
      gender: user.gender,
      weightKg: user.weight,
      heightCm: user.height,
      activityLevel: user.activityLevel,
      fitnessGoal: user.fitnessGoal,
      goalReason: user.goalReason,
    );
  }

  void update(ProfileSetupState Function(ProfileSetupState) updater) {
    state = updater(state);
  }

  /// Clears the reason when the goal changes, because each goal has its own.
  void setFitnessGoal(FitnessGoal goal) {
    if (goal == state.fitnessGoal) return;
    state = state.copyWith(fitnessGoal: goal, goalReason: '');
  }

  /// Saves the completed profile together with its macro targets. The router
  /// opens home once the saved profile arrives through `authStateProvider`.
  Future<void> save() async {
    final currentUser = ref.read(currentUserProvider);
    final targets = state.macroTargets;
    if (state.isSaving || currentUser == null || targets == null) return;

    state = state.copyWith(isSaving: true);
    final result = await ref.read(profileSetupServiceProvider).save(
          user: currentUser.copyWith(
            name: state.name.trim(),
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
    // A successful save can close the screen before this returns.
    if (!ref.mounted) return;
    state = state.copyWith(
      isSaving: false,
      error: result.fold((failure) => failure.message, (_) => null),
    );
  }
}

final profileSetupProvider =
    NotifierProvider.autoDispose<ProfileSetupNotifier, ProfileSetupState>(
  ProfileSetupNotifier.new,
);
