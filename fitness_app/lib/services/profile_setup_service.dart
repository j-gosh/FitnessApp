import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/nutrition/nutrition_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final profileSetupServiceProvider = Provider<ProfileSetupService>((ref) {
  return ProfileSetupService(
    userRepository: ref.watch(userRepositoryProvider),
    nutritionRepository: ref.watch(nutritionRepositoryProvider),
  );
});

class ProfileSetupService {
  const ProfileSetupService({
    required this.userRepository,
    required this.nutritionRepository,
  });

  final UserRepository userRepository;
  final NutritionRepository nutritionRepository;

  /// Saves the profile and the macro targets calculated from it. The targets
  /// are saved even if the profile fails. Returns the first failure, if any.
  Future<Either<Failure, void>> save({
    required User user,
    required int calories,
    required int protein,
    required int fat,
    required int carbs,
  }) async {
    final profile = await userRepository.updateUser(user);
    final targets = await nutritionRepository.saveMacroTargets(
      userId: user.id,
      calories: calories,
      protein: protein,
      fat: fat,
      carbs: carbs,
    );
    return profile.flatMap((_) => targets);
  }
}
