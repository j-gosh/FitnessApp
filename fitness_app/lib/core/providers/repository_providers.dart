import 'package:fitness_app/core/providers/external_providers.dart';
import 'package:fitness_app/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:fitness_app/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:fitness_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:fitness_app/features/nutrition/data/datasources/nutrition_remote_data_source.dart';
import 'package:fitness_app/features/nutrition/data/repositories/nutrition_repository_impl.dart';
import 'package:fitness_app/features/nutrition/domain/repositories/nutrition_repository.dart';
import 'package:fitness_app/features/workout/data/datasources/workout_remote_data_source.dart';
import 'package:fitness_app/features/workout/data/repositories/workout_repository_impl.dart';
import 'package:fitness_app/features/workout/domain/repositories/workout_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

// Data Sources
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(
    firebaseAuth: ref.read(firebaseAuthProvider),
    firestore: ref.read(firestoreProvider),
  );
});

final nutritionRemoteDataSourceProvider = Provider<NutritionRemoteDataSource>((ref) {
  return NutritionRemoteDataSourceImpl(firestore: ref.read(firestoreProvider));
});

final workoutRemoteDataSourceProvider = Provider<WorkoutRemoteDataSource>((ref) {
  return WorkoutRemoteDataSourceImpl(firestore: ref.read(firestoreProvider));
});

// Repositories
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.read(authRemoteDataSourceProvider),
    networkInfo: ref.read(networkInfoProvider),
  );
});

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepositoryImpl(
    remoteDataSource: ref.read(nutritionRemoteDataSourceProvider),
  );
});

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepositoryImpl(
    remoteDataSource: ref.read(workoutRemoteDataSourceProvider),
  );
});
