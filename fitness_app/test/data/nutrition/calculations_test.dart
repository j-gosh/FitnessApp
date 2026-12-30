import 'package:fitness_app/data/nutrition/calculations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final calculations = Calculations();

  group('mifflinStJeorCalculation', () {
    test('adds 5 for men', () {
      // 10 * 80 + 6.25 * 180 - 5 * 30 + 5
      expect(
        calculations.mifflinStJeorCalculation('Male', 30, 80, 180, 1),
        1780,
      );
    });

    test('subtracts 161 for women', () {
      // 10 * 60 + 6.25 * 165 - 5 * 30 - 161
      expect(
        calculations.mifflinStJeorCalculation('Female', 30, 60, 165, 1),
        1320.25,
      );
    });
  });

  test('daily intake applies the activity level and the goal', () {
    int intake(String goal) => calculations.calculateDailyCalorieIntake(
          30,
          'Male',
          80,
          180,
          'Sedentary Lifestyle',
          goal,
        );

    // 1780 * 1.2 = 2136
    expect(intake('Lose Weight'), 1636);
    expect(intake('Gain Weight'), 2636);
  });
}
