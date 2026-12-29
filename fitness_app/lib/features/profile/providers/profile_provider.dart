import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ProfileNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final profileProvider =
    NotifierProvider<ProfileNotifier, void>(ProfileNotifier.new);
