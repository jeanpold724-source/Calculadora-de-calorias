import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/nutrition_constants.dart';

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, DateTime>(
  SelectedDateNotifier.new,
);

class SelectedDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    return NutritionConstants.dateOnly(DateTime.now());
  }

  void selectDate(DateTime date) {
    state = NutritionConstants.dateOnly(date);
  }

  void resetToToday() {
    state = NutritionConstants.dateOnly(DateTime.now());
  }
}
