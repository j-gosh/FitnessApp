import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/features/auth/views/auth_screen.dart';
import 'package:fitness_app/features/auth/views/splash_screen.dart';
import 'package:fitness_app/features/home/views/home_screen.dart';
import 'package:fitness_app/features/nutrition/views/diet_screen.dart';
import 'package:fitness_app/features/profile/views/profile_screen.dart';
import 'package:fitness_app/features/profile/views/profile_setup_screen.dart';
import 'package:fitness_app/features/results/views/results_screen.dart';
import 'package:fitness_app/features/workout/views/programs_screen.dart';
import 'package:fitness_app/routes/route_names.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/',
        name: RouteNames.home,
        builder: (_, __) => const HomeScreen(
          tabs: [ProgramsScreen(), DietScreen(), ResultsScreen()],
        ),
      ),
      GoRoute(
        path: '/auth',
        name: RouteNames.auth,
        builder: (_, __) => const AuthScreen(),
      ),
      GoRoute(
        path: '/profile',
        name: RouteNames.profile,
        builder: (_, __) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile/setup',
        name: RouteNames.profileSetup,
        builder: (_, __) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/splash',
        name: RouteNames.splash,
        builder: (_, __) => const SplashScreen(),
      ),
    ],
    redirect: (context, state) {
      final loc = state.matchedLocation;
      return authState.when(
        data: (user) {
          final isAuth = user != null;
          if (loc == '/splash') {
            return isAuth ? '/' : '/auth';
          }

          if (!isAuth) {
            return loc == '/auth' ? null : '/auth';
          }

          // Authenticated — check if profile is complete
          final profileIncomplete = user.age == 0 || user.name.isEmpty;
          if (profileIncomplete && loc != '/profile/setup') {
            return '/profile/setup';
          }

          if (loc == '/auth') return '/';

          return null;
        },
        loading: () => loc == '/splash' ? null : '/splash',
        error: (_, __) => '/auth',
      );
    },
  );
});
