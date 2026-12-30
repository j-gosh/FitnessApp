import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _Online implements NetworkInfo {
  const _Online();

  @override
  Future<bool> get isConnected async => true;
}

class _FailingCreateRepository extends UserRepository {
  _FailingCreateRepository({required super.firestore})
      : super(networkInfo: const _Online());

  var attempts = 0;

  @override
  Future<Either<Failure, void>> createUser(User user) async {
    attempts++;
    return const Left(AuthFailure('Failed to save user profile'));
  }
}

final _user = User.newAccount(
  id: 'u1',
  email: 'sam@example.com',
  createdAt: DateTime(2026),
);

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() => firestore = FakeFirebaseFirestore());

  /// A container that keeps the auth state alive, like the router does.
  ProviderContainer containerFor(
    MockFirebaseAuth auth, {
    UserRepository? userRepository,
  }) {
    final container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(firestore),
        networkInfoProvider.overrideWithValue(const _Online()),
        if (userRepository != null)
          userRepositoryProvider.overrideWithValue(userRepository),
      ],
    );
    container.listen(authStateProvider, (_, _) {});
    return container;
  }

  MockFirebaseAuth signedInAuth() => MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'sam@example.com'),
      );

  test('is null when signed out', () async {
    final container = containerFor(MockFirebaseAuth());

    expect(await container.read(authStateProvider.future), isNull);
  });

  test('an account without a document has an incomplete profile', () async {
    final container = containerFor(signedInAuth());

    final user = await container.read(authStateProvider.future);

    expect(user?.id, 'u1');
    expect(user?.email, 'sam@example.com');
    expect(user?.isProfileComplete, isFalse);
  });

  test('a saved profile shows up without signing in again', () async {
    final container = containerFor(signedInAuth());
    await container.read(userRepositoryProvider).createUser(_user);
    expect(await container.read(authStateProvider.future), _user);

    await container
        .read(userRepositoryProvider)
        .updateUser(_user.copyWith(name: 'Alex'));
    await pumpEventQueue();

    expect(container.read(currentUserProvider)?.name, 'Alex');
  });

  test('signing out clears the profile', () async {
    final container = containerFor(signedInAuth());
    expect(await container.read(authStateProvider.future), isNotNull);

    await container.read(authRepositoryProvider).signOut();
    await pumpEventQueue();

    expect(container.read(authStateProvider), const AsyncData<User?>(null));
    expect(container.read(currentUserProvider), isNull);
  });

  test('a profile that cannot be read is an error, not a new account',
      () async {
    await firestore.doc('users/u1').set({'id': 'u1'});
    final container = containerFor(signedInAuth());
    await pumpEventQueue();

    expect(container.read(authStateProvider), isA<AsyncError<User?>>());
  });

  test('sign-up succeeds when only the profile document fails', () async {
    final userRepository = _FailingCreateRepository(firestore: firestore);
    final container =
        containerFor(MockFirebaseAuth(), userRepository: userRepository);

    final result = await container
        .read(authRepositoryProvider)
        .signUpWithEmailAndPassword(
          email: 'sam@example.com',
          password: 'password',
        );
    await pumpEventQueue();

    expect(userRepository.attempts, 1);
    expect(result.isRight(), isTrue);
    expect(container.read(currentUserProvider)?.isProfileComplete, isFalse);
  });
}
