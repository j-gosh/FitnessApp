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

  Future<Either<Failure, void>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    const fallback = AuthFailure('Authentication failed');
    try {
      await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return const Right(null);
    } on firebase_auth.FirebaseAuthException catch (e) {
      return Left(AuthFailure(e.message ?? fallback.message));
    } catch (_) {
      return const Left(fallback);
    }
  }

  Future<Either<Failure, void>> signUpWithEmailAndPassword({
    required String email,
    required String password,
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

      final user = User.newAccount(
        id: uid,
        email: email,
        createdAt: DateTime.now(),
      );
      // The account exists by now, so a failed write isn't a failed sign-up.
      // Profile setup writes the document again.
      await userRepository.createUser(user);
      return const Right(null);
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
}
