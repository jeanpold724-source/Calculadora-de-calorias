import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/food_entry.dart';

/// Elemento de lista para cada alimento registrado en el día (RF5).
class FoodEntryTile extends StatelessWidget {
  const FoodEntryTile({
    super.key,
    required this.entry,
    required this.onDelete,
    this.onTap,
  });

  final FoodEntry entry;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isAi = entry.source == FoodSource.aiPhoto;
    final localTime = DateFormat('HH:mm').format(entry.createdAt.toLocal());

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isAi
                    ? colors.inkPrimary.withValues(alpha: 0.08)
                    : colors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isAi ? Icons.auto_awesome_rounded : Icons.restaurant_rounded,
                color: colors.inkPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${entry.source.label} · $localTime',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colors.inkSecondary,
                        ),
                      ),
                      _MacroBadge(
                        label: 'P ${entry.proteinG.round()}g',
                        color: colors.proteinColor,
                      ),
                      _MacroBadge(
                        label: 'C ${entry.carbsG.round()}g',
                        color: colors.carbsColor,
                      ),
                      _MacroBadge(
                        label: 'G ${entry.fatG.round()}g',
                        color: colors.fatColor,
                      ),
                      if (entry.ingredients.isNotEmpty)
                        _MacroBadge(
                          label: '${entry.ingredients.length} ingred.',
                          color: colors.successColor,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${entry.calories.round()} kcal',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: colors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  const _MacroBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
