import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user_providers.g.dart';

@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) {
  return UserRepository(
    firestore: ref.watch(firestoreProvider),
    networkInfo: ref.watch(networkInfoProvider),
  );
}
