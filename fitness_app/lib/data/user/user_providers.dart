import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(
    firestore: ref.watch(firestoreProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
});
