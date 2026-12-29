import 'dart:io';

import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';

/// Reads activity data from Apple Health or Android Health Connect.
class HealthRepository {
  const HealthRepository({required this.health});

  final Health health;

  /// Steps over the last 24 hours, asking for permission first if needed.
  /// Returns 0 when health data isn't available.
  Future<int> getRecentSteps() async {
    try {
      await health.configure();
      await _requestStepsPermission();
      final now = DateTime.now();
      final steps = await health.getTotalStepsInInterval(
        now.subtract(const Duration(hours: 24)),
        now,
      );
      return steps ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _requestStepsPermission() async {
    if (Platform.isAndroid) {
      if (!await Permission.activityRecognition.isGranted) {
        await Permission.activityRecognition.request();
      }
      return;
    }

    const types = [HealthDataType.STEPS];
    if (await health.hasPermissions(types) != true) {
      await health.requestAuthorization(
        types,
        permissions: [HealthDataAccess.READ],
      );
    }
  }
}
