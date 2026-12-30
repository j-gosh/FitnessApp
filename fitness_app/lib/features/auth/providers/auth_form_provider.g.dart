// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_form_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Runs the sign-in and sign-up form. A successful sign-in shows up through
/// `authStateProvider`, which the router watches.

@ProviderFor(AuthFormNotifier)
final authFormProvider = AuthFormNotifierProvider._();

/// Runs the sign-in and sign-up form. A successful sign-in shows up through
/// `authStateProvider`, which the router watches.
final class AuthFormNotifierProvider
    extends $NotifierProvider<AuthFormNotifier, AuthFormState> {
  /// Runs the sign-in and sign-up form. A successful sign-in shows up through
  /// `authStateProvider`, which the router watches.
  AuthFormNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authFormProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authFormNotifierHash();

  @$internal
  @override
  AuthFormNotifier create() => AuthFormNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthFormState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthFormState>(value),
    );
  }
}

String _$authFormNotifierHash() => r'3c122b11c77e433b76fe4e09cfaf2c06ca0e8003';

/// Runs the sign-in and sign-up form. A successful sign-in shows up through
/// `authStateProvider`, which the router watches.

abstract class _$AuthFormNotifier extends $Notifier<AuthFormState> {
  AuthFormState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AuthFormState, AuthFormState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AuthFormState, AuthFormState>,
              AuthFormState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
