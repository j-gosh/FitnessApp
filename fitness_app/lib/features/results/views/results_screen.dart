import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/features/results/providers/results_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animation_progress_bar/flutter_animation_progress_bar.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps = ref.watch(recentStepsProvider).valueOrNull ?? 0;
    final user = ref.watch(currentUserProvider);
    final goalsAsync = ref.watch(userGoalsProvider);
    final exerciseAsync = ref.watch(exerciseHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Results')),
      body: goalsAsync.when(
        data: (goals) {
          final calorieGoal =
              goals != null ? (goals['calorieGoal'] as num?)?.toDouble() ?? 0 : 0.0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Steps card
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.directions_walk, color: Colors.blue),
                    title: const Text('Steps Today'),
                    trailing: Text('$steps',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
                // Calories burned
                if (calorieGoal > 0)
                  exerciseAsync.when(
                    data: (exercises) {
                      double totalBurned = 0;
                      for (final exercise in exercises) {
                        totalBurned += exercise.caloriesBurned;
                      }
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Calories Burned',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${totalBurned.toStringAsFixed(0)} cal',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900)),
                                  Text('of ${calorieGoal.toStringAsFixed(0)} cal'),
                                ],
                              ),
                              const SizedBox(height: 8),
                              FAProgressBar(
                                currentValue: totalBurned,
                                maxValue: calorieGoal,
                                progressColor: Colors.deepPurpleAccent,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    loading: () => const CircularProgressIndicator(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                const SizedBox(height: 16),
                // Goal card
                if (user != null && user.fitnessGoal.isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Current Goal',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                          const SizedBox(height: 8),
                          Text(user.fitnessGoal,
                              style: const TextStyle(
                                  fontSize: 18, color: Colors.black54)),
                        ],
                      ),
                    ),
                  ),
                // Workout history
                if (exerciseAsync.valueOrNull?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 16),
                  const Text('Workout History',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  ...exerciseAsync.requireValue.map((exercise) => Card(
                        child: ListTile(
                          title: Text('Date: ${exercise.id}'),
                          subtitle: Text(
                              'Weight: ${exercise.weight} kg'),
                          trailing: Text(
                              '${exercise.caloriesBurned} cal burned'),
                        ),
                      )),
                ],
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
