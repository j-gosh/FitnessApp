import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/features/auth/views/auth_screen.dart';
import 'package:fitness_app/features/auth/views/splash_screen.dart';
import 'package:fitness_app/features/home/views/home_screen.dart';
import 'package:fitness_app/features/nutrition/views/diet_screen.dart';
import 'package:fitness_app/features/profile/views/profile_screen.dart';
import 'package:fitness_app/features/profile/views/profile_setup_screen.dart';
import 'package:fitness_app/features/results/views/results_screen.dart';
import 'package:fitness_app/features/workout/views/programs_screen.dart';
import 'package:fitness_app/routes/route_names.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter router(Ref ref) {
  // Re-runs the redirect on auth changes. Watching the auth state instead would
  // build a new router each time and lose the current location.
  final authChanges = ValueNotifier(0);
  ref.listen(authStateProvider, (_, _) => authChanges.value++);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: authChanges,
    redirect: (_, state) =>
        authRedirect(ref.read(authStateProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.home,
        builder: (_, _) => const HomeScreen(
          tabs: [ProgramsScreen(), DietScreen(), ResultsScreen()],
        ),
      ),
      GoRoute(
        path: '/auth',
        name: RouteNames.auth,
        builder: (_, _) => const AuthScreen(),
      ),
      GoRoute(
        path: '/profile',
        name: RouteNames.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile/setup',
        name: RouteNames.profileSetup,
        builder: (_, _) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/splash',
        name: RouteNames.splash,
        builder: (_, _) => const SplashScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authChanges.dispose();
  });
  return router;
}

/// Where [location] should lead for the given auth state, or null to stay.
///
/// Returns the final destination in one step: go_router 16 runs the top-level
/// redirect once per navigation, so a redirect to `/` isn't checked again.
@visibleForTesting
String? authRedirect(AsyncValue<User?> auth, String location) {
  final user = auth.value;
  final String target;
  if (!auth.hasValue) {
    target = auth.isLoading ? '/splash' : '/auth';
  } else if (user == null) {
    target = '/auth';
  } else if (!user.isProfileComplete) {
    target = '/profile/setup';
  } else {
    const entryScreens = {'/splash', '/auth', '/profile/setup'};
    target = entryScreens.contains(location) ? '/' : location;
  }
  return target == location ? null : target;
}
