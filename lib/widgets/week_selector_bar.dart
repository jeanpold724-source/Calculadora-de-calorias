import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/selected_date_provider.dart';

/// Barra de navegación semanal de Lunes a Domingo (RF4).
class WeekSelectorBar extends ConsumerWidget {
  const WeekSelectorBar({super.key});

  static const List<String> _dayLabels = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final selectedDate = ref.watch(selectedDateProvider);
    final today = NutritionConstants.dateOnly(DateTime.now());
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - DateTime.monday),
    );
    final days = List<DateTime>.generate(
      7,
      (index) => monday.add(Duration(days: index)),
    );

    final isCurrentWeek =
        !today.isBefore(days.first) && !today.isAfter(days.last);
    final monthLabel = DateFormat('MMMM yyyy', 'es').format(selectedDate);
    final formattedMonth =
        monthLabel[0].toUpperCase() + monthLabel.substring(1);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                formattedMonth,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.inkPrimary,
                ),
              ),
              const Spacer(),
              if (!isCurrentWeek || selectedDate != today)
                TextButton(
                  onPressed: () {
                    ref.read(selectedDateProvider.notifier).resetToToday();
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Text(
                    'Hoy',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: 'Semana anterior',
                onPressed: () {
                  ref.read(selectedDateProvider.notifier).selectDate(
                        selectedDate.subtract(const Duration(days: 7)),
                      );
                },
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                visualDensity: VisualDensity.compact,
                tooltip: 'Semana siguiente',
                onPressed: () {
                  ref.read(selectedDateProvider.notifier).selectDate(
                        selectedDate.add(const Duration(days: 7)),
                      );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(7, (index) {
              final day = days[index];
              final isSelected = day == selectedDate;
              final isToday = day == today;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      ref.read(selectedDateProvider.notifier).selectDate(day);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.ctaBackground
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: !isSelected && isToday
                            ? Border.all(
                                color: colors.inkPrimary,
                                width: 1.4,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _dayLabels[index],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? colors.ctaForeground.withValues(alpha: 0.72)
                                  : colors.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: isSelected
                                  ? colors.ctaForeground
                                  : colors.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isToday
                                  ? (isSelected
                                      ? colors.successColor
                                      : colors.inkPrimary)
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
