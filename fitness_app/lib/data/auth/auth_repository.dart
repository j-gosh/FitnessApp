import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fpdart/fpdart.dart';

class AuthRepository {
  const AuthRepository({
    required this.firebaseAuth,
    required this.userRepository,
    required this.networkInfo,
  });

  final firebase_auth.FirebaseAuth firebaseAuth;
  final UserRepository userRepository;
  final NetworkInfo networkInfo;

  Future<Either<Failure, User>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    const fallback = AuthFailure('Authentication failed');
    try {
      final result = await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = result.user?.uid;
      if (uid == null) return const Left(fallback);

      final user = await userRepository.getUser(uid);
      return user.mapLeft((_) => fallback);
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Left(AuthFailure(e.message ?? fallback.message));
    } catch (_) {
      return const Left(fallback);
    }
  }

  Future<Either<Failure, User>> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    const fallback = AuthFailure('Failed to create account');
    try {
      final result = await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = result.user?.uid;
      if (uid == null) return const Left(fallback);

      // Body stats stay empty until the profile setup screen fills them in.
      final user = User(
        id: uid,
        name: name,
        email: email,
        age: 0,
        gender: '',
        weight: 0.0,
        height: 0.0,
        activityLevel: '',
        fitnessGoal: '',
        goalReason: '',
        createdAt: DateTime.now(),
      );
      final created = await userRepository.createUser(user);
      return created.bimap((_) => fallback, (_) => user);
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Left(AuthFailure(e.message ?? fallback.message));
    } catch (_) {
      return const Left(fallback);
    }
  }

  Future<Either<Failure, void>> signOut() async {
    try {
      await firebaseAuth.signOut();
      return const Right(null);
    } catch (_) {
      return const Left(AuthFailure('Failed to sign out'));
    }
  }

  /// Null when signed out or when the profile document can't be read.
  Future<User?> getCurrentUser() => _profileOf(firebaseAuth.currentUser);

  /// Emits null when signed out or when the profile document can't be read.
  Stream<User?> watchAuthState() =>
      firebaseAuth.authStateChanges().asyncMap(_profileOf);

  Future<Either<Failure, void>> resetPassword(String email) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    const fallback = AuthFailure('Failed to send password reset email');
    try {
      await firebaseAuth.sendPasswordResetEmail(email: email);
      return const Right(null);
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Left(AuthFailure(e.message ?? fallback.message));
    } catch (_) {
      return const Left(fallback);
    }
  }

  Future<Either<Failure, void>> deleteAccount() async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    const fallback = AuthFailure('Failed to delete account');
    try {
      final user = firebaseAuth.currentUser;
      if (user == null) return const Left(fallback);

      final deleted = await userRepository.deleteUser(user.uid);
      if (deleted.isLeft()) return const Left(fallback);

      await user.delete();
      return const Right(null);
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Left(AuthFailure(e.message ?? fallback.message));
    } catch (_) {
      return const Left(fallback);
    }
  }

  Future<User?> _profileOf(firebase_auth.User? firebaseUser) async {
    if (firebaseUser == null) return null;
    final profile = await userRepository.getUser(firebaseUser.uid);
    return profile.toNullable();
  }
}
