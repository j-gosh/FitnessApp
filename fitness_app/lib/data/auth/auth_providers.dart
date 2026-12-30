import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:fitness_app/data/auth/auth_repository.dart';
import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_providers.g.dart';

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  return AuthRepository(
    firebaseAuth: ref.watch(firebaseAuthProvider),
    userRepository: ref.watch(userRepositoryProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
}

/// The Firebase account, or null when signed out.
@Riverpod(keepAlive: true)
Stream<firebase_auth.User?> firebaseAccount(Ref ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
}

/// The signed-in user's profile, or null when signed out.
///
/// Follows the profile document, so a saved profile shows up here. An account
/// without a document gets an empty profile, which the router sends to setup.
@Riverpod(keepAlive: true)
Stream<User?> authState(Ref ref) async* {
  final userRepository = ref.watch(userRepositoryProvider);
  final account = await ref.watch(firebaseAccountProvider.future);
  if (account == null) {
    yield null;
    return;
  }
  yield* userRepository.watchUser(account.uid).map(
        (profile) =>
            profile ??
            User.newAccount(
              id: account.uid,
              email: account.email ?? '',
              createdAt: account.metadata.creationTime ?? DateTime.now(),
            ),
      );
}

@Riverpod(keepAlive: true)
User? currentUser(Ref ref) => ref.watch(authStateProvider).value;
