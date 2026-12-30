import 'package:firebase_core/firebase_core.dart';
import 'package:fitness_app/app.dart';
import 'package:fitness_app/data/core/hive_registrar.g.dart';
import 'package:fitness_app/data/core/open_food_facts.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize OpenFoodFacts
  configureOpenFoodFacts();

  // Initialize Hive for local storage
  await Hive.initFlutter();
  Hive.registerAdapters();

  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers for about 40 seconds, showing a
      // loading state meanwhile. Show errors right away instead.
      retry: (_, _) => null,
      child: const MainApp(),
    ),
  );
}
