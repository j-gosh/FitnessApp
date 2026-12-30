// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
  id: json['id'] as String,
  name: json['name'] as String,
  email: json['email'] as String,
  age: (json['age'] as num).toInt(),
  gender: $enumDecodeNullable(
    _$GenderEnumMap,
    json['gender'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  weight: (json['weight'] as num).toDouble(),
  height: (json['height'] as num).toDouble(),
  activityLevel: $enumDecodeNullable(
    _$ActivityLevelEnumMap,
    json['activityLevel'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  fitnessGoal: $enumDecodeNullable(
    _$FitnessGoalEnumMap,
    json['fitnessGoal'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  goalReason: json['goalReason'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'email': instance.email,
  'age': instance.age,
  'gender': _$GenderEnumMap[instance.gender],
  'weight': instance.weight,
  'height': instance.height,
  'activityLevel': _$ActivityLevelEnumMap[instance.activityLevel],
  'fitnessGoal': _$FitnessGoalEnumMap[instance.fitnessGoal],
  'goalReason': instance.goalReason,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt?.toIso8601String(),
};

const _$GenderEnumMap = {Gender.female: 'Female', Gender.male: 'Male'};

const _$ActivityLevelEnumMap = {
  ActivityLevel.sedentary: 'Sedentary Lifestyle',
  ActivityLevel.light: 'Slighty Active Lifestlye',
  ActivityLevel.moderate: 'Moderately Active Lifestyle',
  ActivityLevel.active: 'Active Lifestyle',
  ActivityLevel.veryActive: 'Very Active Lifestyle',
};

const _$FitnessGoalEnumMap = {
  FitnessGoal.loseWeight: 'Lose Weight',
  FitnessGoal.gainWeight: 'Gain Weight',
};
