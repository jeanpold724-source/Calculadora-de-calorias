import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/nutrition_targets.dart';
import '../services/nutrition_calculator.dart';
import 'profile_provider.dart';

/// Metas nutricionales diarias derivadas reactivamente del [profileProvider].
final nutritionTargetsProvider = Provider<NutritionTargets?>((ref) {
  final profile = ref.watch(profileProvider).valueOrNull;
  if (profile == null) return null;
  return NutritionCalculator.calculateTargets(profile);
});
