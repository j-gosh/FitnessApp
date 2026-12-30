import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculations = Calculations();

  group('mifflinStJeorCalculation', () {
    test('adds 5 for men', () {
      // 10 * 80 + 6.25 * 180 - 5 * 30 + 5
      expect(
        calculations.mifflinStJeorCalculation(Gender.male, 30, 80, 180, 1),
        1780,
      );
    });

    test('subtracts 161 for women', () {
      // 10 * 60 + 6.25 * 165 - 5 * 30 - 161
      expect(
        calculations.mifflinStJeorCalculation(Gender.female, 30, 60, 165, 1),
        1320.25,
      );
    });
  });

  group('macroTargets', () {
    MacroTargets targets(ActivityLevel level, FitnessGoal goal) =>
        calculations.macroTargets(
          age: 30,
          gender: Gender.male,
          weightKg: 80,
          heightCm: 180,
          activityLevel: level,
          goal: goal,
        );

    test('splits calories 40/20/40 to lose weight', () {
      // 1780 * 1.2 - 500
      expect(
        targets(ActivityLevel.sedentary, FitnessGoal.loseWeight),
        (calories: 1636, protein: 164, fat: 36, carbs: 164),
      );
    });

    test('splits calories 30/30/40 to gain weight', () {
      // 1780 * 1.2 + 500
      expect(
        targets(ActivityLevel.sedentary, FitnessGoal.gainWeight),
        (calories: 2636, protein: 198, fat: 88, carbs: 264),
      );
    });

    test('rise with every activity level', () {
      expect(
        [
          for (final level in ActivityLevel.values)
            targets(level, FitnessGoal.loseWeight).calories,
        ],
        [1636, 1948, 2259, 2571, 2882],
      );
    });
  });
}
