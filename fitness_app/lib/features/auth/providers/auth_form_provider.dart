import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AuthFormState {
  const AuthFormState({this.isLoading = false, this.error});

  final bool isLoading;
  final String? error;
}

/// Runs the sign-in and sign-up form. A successful sign-in shows up through
/// `authStateProvider`, which the router watches.
class AuthFormNotifier extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => const AuthFormState();

  Future<void> submit({
    required String email,
    required String password,
    required bool isSignUp,
  }) async {
    if (email.isEmpty || password.isEmpty) {
      state = const AuthFormState(
        error: 'Please enter both email and password',
      );
      return;
    }

    state = const AuthFormState(isLoading: true);
    final repository = ref.read(authRepositoryProvider);
    final result = isSignUp
        ? await repository.signUpWithEmailAndPassword(
            email: email,
            password: password,
          )
        : await repository.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
    // Signing in can close the screen before this returns.
    if (!ref.mounted) return;
    state = AuthFormState(
      error: result.fold((failure) => failure.message, (_) => null),
    );
  }

  void clearError() => state = const AuthFormState();

  Future<void> signOut() => ref.read(authRepositoryProvider).signOut();
}

final authFormProvider =
    NotifierProvider.autoDispose<AuthFormNotifier, AuthFormState>(
  AuthFormNotifier.new,
);
