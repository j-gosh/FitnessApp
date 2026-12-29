import 'package:fitness_app/data/health/health_repository.dart';
import 'package:health/health.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(health: Health());
});
