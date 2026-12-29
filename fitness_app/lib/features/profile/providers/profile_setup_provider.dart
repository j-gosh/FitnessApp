import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/services/profile_setup_service.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Ephemeral form state for the profile setup wizard.
class ProfileSetupState {
  const ProfileSetupState({
    this.name = '',
    this.age = 0,
    this.gender = '',
    this.weightKg = 0.0,
    this.heightCm = 0.0,
    this.activityLevel = '',
    this.fitnessGoal = '',
    this.goalReason = '',
    this.isSaving = false,
  });

  final String name;
  final int age;
  final String gender;
  final double weightKg;
  final double heightCm;
  final String activityLevel;
  final String fitnessGoal;
  final String goalReason;
  final bool isSaving;

  ProfileSetupState copyWith({
    String? name,
    int? age,
    String? gender,
    double? weightKg,
    double? heightCm,
    String? activityLevel,
    String? fitnessGoal,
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
  Future<void> save({
    required int calories,
    required int protein,
    required int fat,
    required int carbs,
  }) async {
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;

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
            calories: calories,
            protein: protein,
            fat: fat,
            carbs: carbs,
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
