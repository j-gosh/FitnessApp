import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/features/profile/providers/profile_provider.dart';
import 'package:fitness_app/features/profile/providers/profile_setup_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class ProfileSetupScreen extends HookConsumerWidget {
  const ProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageController = usePageController();
    final currentPage = useState(0);
    final isSaving =
        ref.watch(profileSetupProvider.select((setup) => setup.isSaving));

    void nextPage() {
      if (currentPage.value < 3) {
        pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        currentPage.value++;
      }
    }

    void prevPage() {
      if (currentPage.value > 0) {
        pageController.previousPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        currentPage.value--;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Setup (${currentPage.value + 1}/4)'),
        leading: currentPage.value > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: isSaving ? null : prevPage,
              )
            : null,
        actions: [
          TextButton(
            onPressed:
                isSaving ? null : ref.read(profileProvider.notifier).signOut,
            child: const Text('Sign Out'),
          ),
        ],
      ),
      body: PageView(
        controller: pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _BasicInfoPage(onNext: nextPage),
          _ActivityGoalPage(onNext: nextPage),
          _GoalReasonPage(onNext: nextPage),
          const _SummaryPage(),
        ],
      ),
    );
  }
}

class _BasicInfoPage extends HookConsumerWidget {
  const _BasicInfoPage({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(profileSetupProvider.notifier);
    final setup = ref.watch(profileSetupProvider);
    final nameController = useTextEditingController(text: setup.name);
    final weightController =
        useTextEditingController(text: _numberText(setup.weightKg));
    final heightController =
        useTextEditingController(text: _numberText(setup.heightCm));

    final ages = [for (var age = 18; age <= 90; age++) age];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Let's start with some basic info.",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Name / Nickname',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => notifier.update((s) => s.copyWith(name: v)),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Gender>(
            initialValue: setup.gender,
            decoration: const InputDecoration(
              labelText: 'Gender',
              border: OutlineInputBorder(),
            ),
            items: Gender.values
                .map((g) => DropdownMenuItem(value: g, child: Text(g.label)))
                .toList(),
            onChanged: (v) => notifier.update((s) => s.copyWith(gender: v)),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: ages.contains(setup.age) ? setup.age : null,
            decoration: const InputDecoration(
              labelText: 'Age',
              border: OutlineInputBorder(),
            ),
            items: ages
                .map((a) => DropdownMenuItem(value: a, child: Text('$a')))
                .toList(),
            onChanged: (v) => notifier.update((s) => s.copyWith(age: v)),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                controller: weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => notifier
                    .update((s) => s.copyWith(weightKg: _parseNumber(v))),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: heightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Height (cm)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => notifier
                    .update((s) => s.copyWith(heightCm: _parseNumber(v))),
              ),
            ),
          ]),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: setup.isBasicInfoComplete ? onNext : null,
              child: const Text('Next'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityGoalPage extends HookConsumerWidget {
  const _ActivityGoalPage({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(profileSetupProvider.notifier);
    final setup = ref.watch(profileSetupProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Activity & Goal',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          const Text('What is your baseline activity level?'),
          const SizedBox(height: 8),
          RadioGroup<ActivityLevel>(
            groupValue: setup.activityLevel,
            onChanged: (v) => notifier.update((s) => s.copyWith(activityLevel: v)),
            child: Column(
              children: [
                for (final level in ActivityLevel.values)
                  RadioListTile(title: Text(level.label), value: level),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('What is your goal?'),
          const SizedBox(height: 8),
          RadioGroup<FitnessGoal>(
            groupValue: setup.fitnessGoal,
            onChanged: (v) {
              if (v != null) notifier.setFitnessGoal(v);
            },
            child: Column(
              children: [
                for (final goal in FitnessGoal.values)
                  RadioListTile(title: Text(goal.label), value: goal),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: setup.isGoalComplete ? onNext : null,
              child: const Text('Next'),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalReasonPage extends HookConsumerWidget {
  const _GoalReasonPage({required this.onNext});
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(profileSetupProvider.notifier);
    final setup = ref.watch(profileSetupProvider);

    final reasons = setup.fitnessGoal?.reasons ?? const [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('What is your main reason?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          RadioGroup<String>(
            groupValue: setup.goalReason,
            onChanged: (v) => notifier.update((s) => s.copyWith(goalReason: v)),
            child: Column(
              children: [
                for (final reason in reasons)
                  RadioListTile(title: Text(reason), value: reason),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: setup.isReasonComplete ? onNext : null,
              child: const Text('Next'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPage extends ConsumerWidget {
  const _SummaryPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(profileSetupProvider);

    final targets = setup.macroTargets;
    if (targets == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Your Summary',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _InfoRow('Name', setup.name),
          _InfoRow('Age', '${setup.age}'),
          _InfoRow('Gender', setup.gender?.label ?? ''),
          _InfoRow('Weight', '${setup.weightKg} kg'),
          _InfoRow('Height', '${setup.heightCm} cm'),
          _InfoRow('Activity', setup.activityLevel?.label ?? ''),
          _InfoRow('Goal', setup.fitnessGoal?.label ?? ''),
          _InfoRow('Reason', setup.goalReason),
          const Divider(height: 32),
          const Text('Recommended Daily Macros',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _MacroChip('Calories', '${targets.calories}'),
            _MacroChip('Protein', '${targets.protein}g'),
            _MacroChip('Fat', '${targets.fat}g'),
            _MacroChip('Carbs', '${targets.carbs}g'),
          ]),
          const SizedBox(height: 32),
          if (setup.error case final error?) ...[
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: setup.isSaving
                  ? null
                  : ref.read(profileSetupProvider.notifier).save,
              child: setup.isSaving
                  ? const CircularProgressIndicator()
                  : const Text('Save & Continue'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The text for a weight or height field, empty while it has no answer.
String _numberText(double value) {
  if (value == 0) return '';
  return value == value.roundToDouble() ? '${value.round()}' : '$value';
}

/// Zero when [text] isn't a number, which keeps the page incomplete. Accepts a
/// decimal comma, because some keyboards only offer that.
double _parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
