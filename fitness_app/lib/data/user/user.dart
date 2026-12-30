import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

// The @JsonValue strings below are stored in Firestore. Changing one makes
// existing profiles read as incomplete.

enum Gender {
  @JsonValue('Female')
  female('Female'),
  @JsonValue('Male')
  male('Male');

  const Gender(this.label);

  final String label;
}

enum ActivityLevel {
  @JsonValue('Sedentary Lifestyle')
  sedentary('Sedentary Lifestyle', 1.2),
  @JsonValue('Slighty Active Lifestlye') // Misspelled in existing documents.
  light('Slightly Active Lifestyle', 1.375),
  @JsonValue('Moderately Active Lifestyle')
  moderate('Moderately Active Lifestyle', 1.55),
  @JsonValue('Active Lifestyle')
  active('Active Lifestyle', 1.725),
  @JsonValue('Very Active Lifestyle')
  veryActive('Very Active Lifestyle', 1.9);

  const ActivityLevel(this.label, this.multiplier);

  final String label;

  /// Daily energy use relative to the basal metabolic rate.
  final double multiplier;
}

enum FitnessGoal {
  @JsonValue('Lose Weight')
  loseWeight('Lose Weight', [
    'Lack of time',
    'Did not enjoy healthier food',
    'Difficult to make food choices',
    'Social eating and events',
    'Food cravings',
    'Lack of progress',
  ]),
  @JsonValue('Gain Weight')
  gainWeight('Gain Weight', [
    'Competitive sport performance',
    'Gain muscle for general fitness',
    'I am underweight',
    'My healthcare provider suggested it',
    'Other',
  ]);

  const FitnessGoal(this.label, this.reasons);

  final String label;

  /// The reasons a user can pick from for this goal.
  final List<String> reasons;
}

@JsonSerializable()
class User extends Equatable {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.age,
    required this.gender,
    required this.weight,
    required this.height,
    required this.activityLevel,
    required this.fitnessGoal,
    required this.goalReason,
    required this.createdAt,
    this.updatedAt,
  });

  /// An account that hasn't been through profile setup yet.
  factory User.newAccount({
    required String id,
    required String email,
    required DateTime createdAt,
  }) {
    return User(
      id: id,
      name: email.split('@').first,
      email: email,
      age: 0,
      gender: null,
      weight: 0,
      height: 0,
      activityLevel: null,
      fitnessGoal: null,
      goalReason: '',
      createdAt: createdAt,
    );
  }

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);

  final String id;
  final String name;
  final String email;
  final int age;
  @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
  final Gender? gender;
  final double weight; // in kg
  final double height; // in cm
  @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
  final ActivityLevel? activityLevel;
  @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
  final FitnessGoal? fitnessGoal;
  final String goalReason;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Whether setup collected a name and everything the macro targets need.
  bool get isProfileComplete =>
      name.trim().isNotEmpty &&
      age > 0 &&
      gender != null &&
      weight > 0 &&
      height > 0 &&
      activityLevel != null &&
      fitnessGoal != null;

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        age,
        gender,
        weight,
        height,
        activityLevel,
        fitnessGoal,
        goalReason,
        createdAt,
        updatedAt,
      ];

  Map<String, dynamic> toJson() => _$UserToJson(this);

  User copyWith({
    String? id,
    String? name,
    String? email,
    int? age,
    Gender? gender,
    double? weight,
    double? height,
    ActivityLevel? activityLevel,
    FitnessGoal? fitnessGoal,
    String? goalReason,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      activityLevel: activityLevel ?? this.activityLevel,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      goalReason: goalReason ?? this.goalReason,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
