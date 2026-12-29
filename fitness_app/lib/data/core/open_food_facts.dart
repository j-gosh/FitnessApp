import 'package:openfoodfacts/openfoodfacts.dart';

/// Must run before the first OpenFoodFacts request.
void configureOpenFoodFacts() {
  OpenFoodAPIConfiguration.userAgent = UserAgent(name: 'fitnessapp');
}
