// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_setup_service.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(profileSetupService)
final profileSetupServiceProvider = ProfileSetupServiceProvider._();

final class ProfileSetupServiceProvider
    extends
        $FunctionalProvider<
          ProfileSetupService,
          ProfileSetupService,
          ProfileSetupService
        >
    with $Provider<ProfileSetupService> {
  ProfileSetupServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileSetupServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileSetupServiceHash();

  @$internal
  @override
  $ProviderElement<ProfileSetupService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ProfileSetupService create(Ref ref) {
    return profileSetupService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileSetupService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileSetupService>(value),
    );
  }
}

String _$profileSetupServiceHash() =>
    r'345e8461e37b91c1f5d9f65b5fa5ae519ac692b4';
