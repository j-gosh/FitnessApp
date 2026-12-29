import 'package:fitness_app/data/auth/auth_repository.dart';
import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    firebaseAuth: ref.watch(firebaseAuthProvider),
    userRepository: ref.watch(userRepositoryProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

/// The signed-in user's profile, or null when signed out.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthState();
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull;
});
