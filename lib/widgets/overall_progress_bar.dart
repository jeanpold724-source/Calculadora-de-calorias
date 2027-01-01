import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/user_profile.dart';

/// Barra de progreso temporal y evolución acumulada de peso (RF6).
class OverallProgressBar extends StatelessWidget {
  const OverallProgressBar({
    super.key,
    required this.profile,
    this.referenceDate,
  });

  final UserProfile profile;
  final DateTime? referenceDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final today = NutritionConstants.dateOnly(referenceDate ?? DateTime.now());
    final startUtc = DateTime.utc(
      profile.startDate.year,
      profile.startDate.month,
      profile.startDate.day,
    );
    final targetUtc = DateTime.utc(
      profile.targetDate.year,
      profile.targetDate.month,
      profile.targetDate.day,
    );
    final todayUtc = DateTime.utc(today.year, today.month, today.day);

    final totalDays = math.max(1, targetUtc.difference(startUtc).inDays);
    final elapsedDiff = todayUtc.difference(startUtc).inDays;
    final currentDay = (elapsedDiff + 1).clamp(1, totalDays);
    final timeProgress = (elapsedDiff / totalDays).clamp(0.0, 1.0);
    final timePercentage = (timeProgress * 100).round();

    final dateFormatter = DateFormat('dd MMM yyyy', 'es');
    final weightSummary = _buildWeightSummary(profile);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Progreso general del plan',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: colors.inkPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Día $currentDay de $totalDays · $timePercentage%',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: colors.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: timeProgress,
              minHeight: 8,
              backgroundColor: colors.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(colors.inkPrimary),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Inicio: ${dateFormatter.format(profile.startDate)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.inkSecondary,
                ),
              ),
              Text(
                'Meta: ${dateFormatter.format(profile.targetDate)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.inkSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: colors.borderSubtle),
          const SizedBox(height: 14),
          Row(
            children: [
              _WeightNode(
                label: 'Inicial',
                weightKg: profile.initialWeightKg,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: colors.inkSecondary,
                ),
              ),
              _WeightNode(
                label: 'Actual',
                weightKg: profile.currentWeightKg,
                highlighted: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: colors.inkSecondary,
                ),
              ),
              _WeightNode(
                label: 'Meta',
                weightKg: profile.targetWeightKg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: weightSummary.progress,
                    minHeight: 6,
                    backgroundColor: colors.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      colors.successColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                weightSummary.statusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.successColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  _WeightProgressSummary _buildWeightSummary(UserProfile profile) {
    final totalDelta = (profile.targetWeightKg - profile.initialWeightKg).abs();
    if (profile.goalType == GoalType.maintain || totalDelta < 0.1) {
      final diffFromStart = profile.currentWeightKg - profile.initialWeightKg;
      final sign = diffFromStart > 0 ? '+' : '';
      return _WeightProgressSummary(
        progress: 1.0,
        statusLabel: diffFromStart.abs() < 0.1
            ? 'Peso estable'
            : '$sign${diffFromStart.toStringAsFixed(1)} kg',
      );
    }

    if (profile.goalType == GoalType.lose) {
      final lost = profile.initialWeightKg - profile.currentWeightKg;
      final targetLoss = profile.initialWeightKg - profile.targetWeightKg;
      final progress =
          targetLoss > 0 ? (lost / targetLoss).clamp(0.0, 1.0) : 0.0;
      final label = lost >= 0
          ? '-${lost.toStringAsFixed(1)} kg logrados'
          : '+${lost.abs().toStringAsFixed(1)} kg';
      return _WeightProgressSummary(progress: progress, statusLabel: label);
    }

    final gained = profile.currentWeightKg - profile.initialWeightKg;
    final targetGain = profile.targetWeightKg - profile.initialWeightKg;
    final progress =
        targetGain > 0 ? (gained / targetGain).clamp(0.0, 1.0) : 0.0;
    final label = gained >= 0
        ? '+${gained.toStringAsFixed(1)} kg logrados'
        : '${gained.toStringAsFixed(1)} kg';
    return _WeightProgressSummary(progress: progress, statusLabel: label);
  }
}

class _WeightProgressSummary {
  const _WeightProgressSummary({
    required this.progress,
    required this.statusLabel,
  });

  final double progress;
  final String statusLabel;
}

class _WeightNode extends StatelessWidget {
  const _WeightNode({
    required this.label,
    required this.weightKg,
    this.highlighted = false,
  });

  final String label;
  final double weightKg;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: highlighted ? colors.ctaBackground : colors.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: highlighted
                    ? colors.ctaForeground.withValues(alpha: 0.72)
                    : colors.inkSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${weightKg.toStringAsFixed(1)} kg',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: highlighted ? colors.ctaForeground : colors.inkPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
