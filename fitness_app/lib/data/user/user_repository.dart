import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fpdart/fpdart.dart';

/// Owns the `users` collection.
class UserRepository {
  const UserRepository({required this.firestore, required this.networkInfo});

  final FirebaseFirestore firestore;
  final NetworkInfo networkInfo;

  DocumentReference<Map<String, dynamic>> _userDoc(String id) =>
      firestore.collection('users').doc(id);

  Future<Either<Failure, User>> getUser(String id) async {
    try {
      final data = (await _userDoc(id).get()).data();
      if (data == null) {
        return const Left(AuthFailure('User profile not found'));
      }
      return Right(User.fromJson(data));
    } catch (_) {
      return const Left(AuthFailure('Failed to get user profile'));
    }
  }

  /// The profile as it changes, or null while the document doesn't exist.
  ///
  /// Only emits what the server confirmed: local writes it may still reject are
  /// skipped, and so is a document that's only missing from the offline cache.
  Stream<User?> watchUser(String id) {
    return _userDoc(id)
        .snapshots(includeMetadataChanges: true)
        .where(
          (doc) =>
              !doc.metadata.hasPendingWrites &&
              (doc.exists || !doc.metadata.isFromCache),
        )
        .map((doc) {
          final data = doc.data();
          return data == null ? null : User.fromJson(data);
        })
        .distinct();
  }

  Future<Either<Failure, void>> createUser(User user) async {
    try {
      await _userDoc(user.id).set(user.toJson());
      return const Right(null);
    } catch (_) {
      return const Left(AuthFailure('Failed to save user profile'));
    }
  }

  Future<Either<Failure, User>> updateUser(User user) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure());
    }

    try {
      final updated = user.copyWith(updatedAt: DateTime.now());
      await _userDoc(user.id).set(updated.toJson());
      return Right(updated);
    } catch (_) {
      return const Left(AuthFailure('Failed to update profile'));
    }
  }

  Future<Either<Failure, void>> deleteUser(String id) async {
    try {
      await _userDoc(id).delete();
      return const Right(null);
    } catch (_) {
      return const Left(AuthFailure('Failed to delete user profile'));
    }
  }
}
