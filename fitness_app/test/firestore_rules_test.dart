import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every place the app stores data that belongs to the user `u1`.
const _userPaths = [
  'users/u1',
  'userDailyMacroTotals/u1',
  'goals/u1',
  'userDailyMacros/u1/2026-3-7/totals',
  'breakfastItems/u1/2026-3-7/e1',
  'lunchItems/u1/2026-3-7/e1',
  'dinnerItems/u1/2026-3-7/e1',
  'snackItems/u1/2026-3-7/e1',
  'usersData/u1/recipes/r1',
  'workoutHistory/u1/dailyData/2026-3-7',
];

void main() {
  // Tests run from fitness_app/. The rules are at the repo root. The fake's
  // parser doesn't accept the semicolon after the version.
  final rules = File('../firestore.rules')
      .readAsStringSync()
      .replaceFirst("rules_version = '2';", "rules_version = '2'");

  FirebaseFirestore firestoreAs(String? uid) => FakeFirebaseFirestore(
        securityRules: rules,
        authObject: Stream.value(uid == null ? null : {'uid': uid}),
      );

  Matcher denied() => throwsA(
        isA<Exception>()
            .having((e) => '$e', 'message', contains('is not allowed')),
      );

  for (final path in _userPaths) {
    group(path, () {
      test('its owner can write, read and delete it', () async {
        final doc = firestoreAs('u1').doc(path);

        await doc.set({'a': 1});
        await doc.update({'a': 2});
        expect((await doc.get()).data(), {'a': 2});
        await doc.delete();
      });

      for (final (who, uid) in [('another user', 'u2'), ('a signed-out user', null)]) {
        test('$who is denied', () async {
          final doc = firestoreAs(uid).doc(path);

          await expectLater(doc.set({'a': 1}), denied());
          await expectLater(doc.get(), denied());
          await expectLater(doc.delete(), denied());
        });
      }
    });
  }

  group('exercises', () {
    test('signed-in users can read but not change them', () async {
      final doc = firestoreAs('u1').doc('exercises/cardio');

      await expectLater(doc.get(), completes);
      await expectLater(doc.set({'a': 1}), denied());
      await expectLater(doc.delete(), denied());
    });

    test('signed-out users are denied', () async {
      await expectLater(
        firestoreAs(null).doc('exercises/cardio').get(),
        denied(),
      );
    });
  });

  test('collections the app does not use are denied', () async {
    await expectLater(
      firestoreAs('u1').doc('publicUserAccounts/u1').get(),
      denied(),
    );
  });
}
