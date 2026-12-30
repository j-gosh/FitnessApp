import 'package:fitness_app/data/user/user.dart';

/// Daily calories, and grams of each macro.
typedef MacroTargets = ({int calories, int protein, int fat, int carbs});

/// Nutrition and calorie calculation utilities used in the profile setup summary.
class Calculations {
  const Calculations();

  /// The daily targets recommended for a profile.
  MacroTargets macroTargets({
    required int age,
    required Gender gender,
    required double weightKg,
    required double heightCm,
    required ActivityLevel activityLevel,
    required FitnessGoal goal,
  }) {
    final calories = calculateDailyCalorieIntake(
      age,
      gender,
      weightKg.round(),
      heightCm,
      activityLevel,
      goal,
    );
    return (
      calories: calories,
      protein: calculateDvProtein(calories, goal),
      fat: calculateDvFat(calories, goal),
      carbs: calculateDvCarbs(calories),
    );
  }

  /// calculates daily value of protein based on total calories and goal.
  /// 10 - 35 % of all calories
  int calculateDvProtein(int calories, FitnessGoal goal) {
    final share = switch (goal) {
      FitnessGoal.loseWeight => 0.40,
      FitnessGoal.gainWeight => 0.30,
    };
    return ((calories * share) / 4).round();
  }

  /// calculates daily value of fat based on total calories and goal.
  /// 20 -35 %
  int calculateDvFat(int calories, FitnessGoal goal) {
    final share = switch (goal) {
      FitnessGoal.loseWeight => 0.20,
      FitnessGoal.gainWeight => 0.30,
    };
    return ((calories * share) / 9).round();
  }

  /// calculates daily value of carbs based on total calories.
  /// 40 -65 %
  int calculateDvCarbs(int calories) => ((calories * 0.40) / 4).round();

  ///Calculating using the Mifflin-St. Jeor equation
  double mifflinStJeorCalculation(
    Gender gender,
    int age,
    int weight,
    double height,
    double activityLevel,
  ) {
    final offset = switch (gender) {
      Gender.female => -161,
      Gender.male => 5,
    };
    return ((10 * weight) + (6.25 * height) - (5 * age) + offset) *
        activityLevel;
  }

  ///Calculate calorie intake based on user values and BMR formulas
  int calculateDailyCalorieIntake(
    int age,
    Gender gender,
    int weight,
    double height,
    ActivityLevel activityLevel,
    FitnessGoal goal,
  ) {
    final maintenance = mifflinStJeorCalculation(
      gender,
      age,
      weight,
      height,
      activityLevel.multiplier,
    ).round();
    return switch (goal) {
      FitnessGoal.loseWeight => maintenance - 500,
      FitnessGoal.gainWeight => maintenance + 500,
    };
  }
}
