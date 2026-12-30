import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:fitness_app/app.dart';
import 'package:fitness_app/data/core/core_providers.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_providers.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:fitness_app/features/home/views/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _FakeNetworkInfo implements NetworkInfo {
  bool connected = true;

  @override
  Future<bool> get isConnected async => connected;
}

/// Can't read the profile until [canRead] is set.
class _UnreadableUserRepository extends UserRepository {
  _UnreadableUserRepository({
    required super.firestore,
    required super.networkInfo,
  });

  var canRead = false;

  @override
  Stream<User?> watchUser(String id) =>
      canRead ? super.watchUser(id) : Stream.error('permission-denied');
}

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
  goalReason: 'Food cravings',
);

void main() {
  late FakeFirebaseFirestore firestore;
  late _FakeNetworkInfo network;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    network = _FakeNetworkInfo();
  });

  Future<void> launch(
    WidgetTester tester,
    MockFirebaseAuth auth, {
    UserRepository? userRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(firestore),
          networkInfoProvider.overrideWithValue(network),
          if (userRepository != null)
            userRepositoryProvider.overrideWithValue(userRepository),
        ],
        child: const MainApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Launches the app for a signed-in account, with [profile] in Firestore.
  Future<void> launchSignedIn(
    WidgetTester tester,
    User? profile, {
    UserRepository? userRepository,
  }) async {
    if (profile != null) {
      await firestore.doc('users/u1').set(profile.toJson());
    }
    await launch(
      tester,
      MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'sam@example.com'),
      ),
      userRepository: userRepository,
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String field, String option) async {
    await tapText(tester, field);
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  bool nextIsEnabled(WidgetTester tester) => tester
      .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Next'))
      .enabled;

  Future<void> fillInBasicInfo(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Name / Nickname'),
      'Sam',
    );
    await pick(tester, 'Gender', 'Male');
    await pick(tester, 'Age', '19');
    expect(nextIsEnabled(tester), isFalse);
    await tester.enterText(find.widgetWithText(TextField, 'Weight (kg)'), '80');
    await tester.enterText(
      find.widgetWithText(TextField, 'Height (cm)'),
      '180,5',
    );
    await tester.pump();
    expect(nextIsEnabled(tester), isTrue);
  }

  Future<void> fillInSetup(WidgetTester tester) async {
    await fillInBasicInfo(tester);
    await tapText(tester, 'Next');
    await tapText(tester, 'Slightly Active Lifestyle');
    await tapText(tester, 'Lose Weight');
    await tapText(tester, 'Next');
    await tapText(tester, 'Food cravings');
    await tapText(tester, 'Next');
    expect(find.text('Setup (4/4)'), findsOneWidget);
  }

  testWidgets('a new user signs up, sets up a profile and lands on home',
      (tester) async {
    await launch(tester, MockFirebaseAuth());
    await tapText(tester, "Don't have an account? Sign Up");
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'sam@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Setup (1/4)'), findsOneWidget);

    await fillInSetup(tester);
    await tapText(tester, 'Save & Continue');
    expect(find.byType(HomeScreen), findsOneWidget);

    final profile = (await firestore.collection('users').get()).docs.single;
    expect(profile.data(), containsPair('name', 'Sam'));
    expect(profile.data(), containsPair('height', 180.5));
    expect(
      profile.data(),
      containsPair('activityLevel', 'Slighty Active Lifestlye'),
    );
    final targets =
        await firestore.doc('userDailyMacroTotals/${profile.id}').get();
    expect(targets.data()?['calories'], greaterThan(0));
  });

  testWidgets('setup opens again after relaunching with an incomplete profile',
      (tester) async {
    await launchSignedIn(tester, _incomplete);
    expect(find.text('Setup (1/4)'), findsOneWidget);
  });

  testWidgets('setup opens for an account without a profile document',
      (tester) async {
    await launchSignedIn(tester, null);
    expect(find.text('Setup (1/4)'), findsOneWidget);
  });

  testWidgets('home opens after relaunching with a complete profile',
      (tester) async {
    await launchSignedIn(tester, _complete);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a failed save stays on the summary and can be retried',
      (tester) async {
    await launchSignedIn(tester, _incomplete);
    await fillInSetup(tester);

    network.connected = false;
    await tapText(tester, 'Save & Continue');
    expect(find.text('Setup (4/4)'), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);

    network.connected = true;
    await tapText(tester, 'Save & Continue');
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('answers are kept when going back a page', (tester) async {
    await launchSignedIn(tester, _incomplete);
    await fillInBasicInfo(tester);
    // A focused field would keep its page alive, so its text would survive
    // without being restored.
    FocusManager.instance.primaryFocus?.unfocus();
    await tapText(tester, 'Next');

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Setup (1/4)'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('180.5'), findsOneWidget);
    expect(nextIsEnabled(tester), isTrue);
  });

  testWidgets('signing out of setup forgets the answers', (tester) async {
    await launchSignedIn(tester, _incomplete);
    await fillInBasicInfo(tester);

    await tapText(tester, 'Sign Out');
    expect(find.text("Don't have an account? Sign Up"), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'sam@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'password',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Setup (1/4)'), findsOneWidget);
    expect(find.text('80'), findsNothing);
  });

  testWidgets('a profile that cannot be read offers a way out', (tester) async {
    final userRepository = _UnreadableUserRepository(
      firestore: firestore,
      networkInfo: network,
    );
    await launchSignedIn(tester, _complete, userRepository: userRepository);
    expect(find.text("Couldn't load your profile."), findsOneWidget);

    userRepository.canRead = true;
    await tapText(tester, 'Try again');
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a user whose profile cannot be read can sign out',
      (tester) async {
    await launchSignedIn(
      tester,
      _complete,
      userRepository: _UnreadableUserRepository(
        firestore: firestore,
        networkInfo: network,
      ),
    );

    await tapText(tester, 'Sign Out');
    expect(find.text("Don't have an account? Sign Up"), findsOneWidget);
  });
}
