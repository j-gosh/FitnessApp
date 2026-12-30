import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/nutrition/nutrition_providers.dart';
import 'package:fitness_app/data/nutrition/nutrition_repository.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_setup_service.g.dart';

@Riverpod(keepAlive: true)
ProfileSetupService profileSetupService(Ref ref) {
  return ProfileSetupService(
    userRepository: ref.watch(userRepositoryProvider),
    nutritionRepository: ref.watch(nutritionRepositoryProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
}

class ProfileSetupService {
  const ProfileSetupService({
    required this.userRepository,
    required this.nutritionRepository,
    required this.networkInfo,
  });

  final UserRepository userRepository;
  final NutritionRepository nutritionRepository;
  final NetworkInfo networkInfo;

  /// Firestore writes wait for a connection instead of failing.
  static const saveTimeout = Duration(seconds: 15);

  /// Saves the macro targets, then the profile they were calculated from.
  ///
  /// The profile goes last because a complete profile is what ends setup. If
  /// anything fails before that, the user stays in setup and can save again.
  Future<Either<Failure, void>> save({
    required User user,
    required MacroTargets targets,
  }) {
    return _save(user, targets).timeout(
      saveTimeout,
      onTimeout: () => const Left(NetworkFailure()),
    );
  }

  Future<Either<Failure, void>> _save(User user, MacroTargets targets) async {
    if (!await networkInfo.isConnected) return const Left(NetworkFailure());

    final savedTargets = await nutritionRepository.saveMacroTargets(
      userId: user.id,
      targets: targets,
    );
    if (savedTargets.isLeft()) return savedTargets;

    return userRepository.updateUser(user);
  }
}
