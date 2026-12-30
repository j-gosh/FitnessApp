import 'package:fitness_app/data/user/user.dart';
import 'package:flutter_test/flutter_test.dart';

final _json = <String, dynamic>{
  'id': 'u1',
  'name': 'Sam',
  'email': 'sam@example.com',
  'age': 30,
  'gender': 'Female',
  'weight': 60.5,
  'height': 170.0,
  'activityLevel': 'Active Lifestyle',
  'fitnessGoal': 'Lose Weight',
  'goalReason': 'Food cravings',
  'createdAt': '2026-01-01T00:00:00.000',
  'updatedAt': null,
};

void main() {
  group('stored values', () {
    test('every gender, activity level and goal keeps its stored string', () {
      void expectRoundTrip(String key, Map<String, Object> values) {
        values.forEach((stored, value) {
          final user = User.fromJson({..._json, key: stored});
          expect(user.props, contains(value));
          expect(user.toJson()[key], stored);
        });
      }

      expectRoundTrip('gender', {
        'Female': Gender.female,
        'Male': Gender.male,
      });
      expectRoundTrip('activityLevel', {
        'Sedentary Lifestyle': ActivityLevel.sedentary,
        'Slighty Active Lifestlye': ActivityLevel.light,
        'Moderately Active Lifestyle': ActivityLevel.moderate,
        'Active Lifestyle': ActivityLevel.active,
        'Very Active Lifestyle': ActivityLevel.veryActive,
      });
      expectRoundTrip('fitnessGoal', {
        'Lose Weight': FitnessGoal.loseWeight,
        'Gain Weight': FitnessGoal.gainWeight,
      });
    });

    test('empty and unknown values read as null', () {
      for (final stored in ['', 'Something else', null]) {
        final user = User.fromJson({
          ..._json,
          'gender': stored,
          'activityLevel': stored,
          'fitnessGoal': stored,
        });
        expect(user.gender, isNull);
        expect(user.activityLevel, isNull);
        expect(user.fitnessGoal, isNull);
      }
    });
  });

  group('isProfileComplete', () {
    test('is true when setup filled everything in', () {
      expect(User.fromJson(_json).isProfileComplete, isTrue);
    });

    for (final MapEntry(:key, :value) in {
      'name': '  ',
      'age': 0,
      'gender': '',
      'weight': 0,
      'height': 0,
      'activityLevel': '',
      'fitnessGoal': '',
    }.entries) {
      test('is false without $key', () {
        final user = User.fromJson({..._json, key: value});
        expect(user.isProfileComplete, isFalse);
      });
    }

    test('is false for a new account', () {
      final user = User.newAccount(
        id: 'u1',
        email: 'sam@example.com',
        createdAt: DateTime(2026),
      );
      expect(user.name, 'sam');
      expect(user.isProfileComplete, isFalse);
    });
  });
}
