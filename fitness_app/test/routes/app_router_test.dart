import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/routes/app_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final _incomplete = User.newAccount(
  id: 'u1',
  email: 'sam@example.com',
  createdAt: DateTime(2026),
);

final _complete = _incomplete.copyWith(
  age: 30,
  gender: Gender.female,
  weight: 60,
  height: 170,
  activityLevel: ActivityLevel.active,
  fitnessGoal: FitnessGoal.loseWeight,
);

void main() {
  const locations = ['/splash', '/auth', '/profile/setup', '/', '/profile'];

  /// Where a user ends up when they open each location.
  Map<String, String> destinations(AsyncValue<User?> auth) => {
        for (final location in locations)
          location: authRedirect(auth, location) ?? location,
      };

  Matcher allLeadTo(String target) =>
      equals({for (final location in locations) location: target});

  test('waits on splash until the auth state is known', () {
    expect(
      destinations(const AsyncLoading<User?>()),
      allLeadTo('/splash'),
    );
  });

  test('signed-out users only reach the auth screen', () {
    expect(destinations(const AsyncData<User?>(null)), allLeadTo('/auth'));
  });

  test('an auth error leads to the auth screen', () {
    expect(
      destinations(const AsyncError<User?>('error', StackTrace.empty)),
      allLeadTo('/auth'),
    );
  });

  test('users with an incomplete profile only reach setup', () {
    expect(
      destinations(AsyncData<User?>(_incomplete)),
      allLeadTo('/profile/setup'),
    );
  });

  test('users with a complete profile skip splash, auth and setup', () {
    expect(destinations(AsyncData<User?>(_complete)), {
      '/splash': '/',
      '/auth': '/',
      '/profile/setup': '/',
      '/': '/',
      '/profile': '/profile',
    });
  });
}
