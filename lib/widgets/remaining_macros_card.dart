import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../providers/food_log_provider.dart';

/// Tarjeta principal con calorías y macronutrientes RESTANTES del día (RF5).
class RemainingMacrosCard extends StatelessWidget {
  const RemainingMacrosCard({super.key, required this.summary});

  final DailyMacroSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final remainingKcal = summary.remainingCalories;
    final isOverCalories = remainingKcal < 0;
    final progress = summary.targetCalories > 0
        ? (summary.consumedCalories / summary.targetCalories).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 146,
                height: 146,
                child: CustomPaint(
                  painter: _CalorieRingPainter(
                    progress: progress,
                    ringColor:
                        isOverCalories ? colors.dangerColor : colors.inkPrimary,
                    trackColor: colors.surfaceMuted,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isOverCalories
                                ? '+${remainingKcal.abs()}'
                                : '$remainingKcal',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: isOverCalories
                                  ? colors.dangerColor
                                  : colors.inkPrimary,
                            ),
                          ),
                          Text(
                            isOverCalories ? 'kcal excedidas' : 'kcal restantes',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isOverCalories
                                  ? colors.dangerColor
                                  : colors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Balance de hoy',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CalorieStatRow(
                      label: 'Meta diaria',
                      value: '${summary.targetCalories} kcal',
                    ),
                    const SizedBox(height: 8),
                    _CalorieStatRow(
                      label: 'Consumidas',
                      value: '${summary.consumedCalories.round()} kcal',
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isOverCalories
                            ? colors.dangerColor.withValues(alpha: 0.12)
                            : colors.successColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOverCalories
                            ? '+${remainingKcal.abs()} excedidas'
                            : 'En objetivo',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isOverCalories
                              ? colors.dangerColor
                              : colors.successColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Divider(height: 1, color: colors.borderSubtle),
          const SizedBox(height: 18),
          _MacroProgressRow(
            label: 'Proteínas',
            targetGrams: summary.targetProteinG,
            consumedGrams: summary.consumedProteinG,
            remainingGrams: summary.remainingProteinG,
            accentColor: colors.proteinColor,
          ),
          const SizedBox(height: 14),
          _MacroProgressRow(
            label: 'Carbohidratos',
            targetGrams: summary.targetCarbsG,
            consumedGrams: summary.consumedCarbsG,
            remainingGrams: summary.remainingCarbsG,
            accentColor: colors.carbsColor,
          ),
          const SizedBox(height: 14),
          _MacroProgressRow(
            label: 'Grasas',
            targetGrams: summary.targetFatG,
            consumedGrams: summary.consumedFatG,
            remainingGrams: summary.remainingFatG,
            accentColor: colors.fatColor,
          ),
        ],
      ),
    );
  }
}

class _CalorieStatRow extends StatelessWidget {
  const _CalorieStatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: colors.inkSecondary),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: colors.inkPrimary,
          ),
        ),
      ],
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  const _MacroProgressRow({
    required this.label,
    required this.targetGrams,
    required this.consumedGrams,
    required this.remainingGrams,
    required this.accentColor,
  });

  final String label;
  final int targetGrams;
  final double consumedGrams;
  final int remainingGrams;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isExceeded = remainingGrams < 0;
    final ratio = targetGrams > 0
        ? (consumedGrams / targetGrams).clamp(0.0, 1.0)
        : 0.0;
    final activeColor = isExceeded ? colors.dangerColor : accentColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colors.inkPrimary,
              ),
            ),
            const Spacer(),
            Text(
              isExceeded
                  ? '+${remainingGrams.abs()}g excedidas'
                  : '${remainingGrams}g restantes',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isExceeded ? colors.dangerColor : colors.inkPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '(${consumedGrams.round()}/$targetGrams g)',
              style: TextStyle(
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: colors.inkSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: colors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(activeColor),
          ),
        ),
      ],
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  _CalorieRingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 12.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.trackColor != trackColor;
  }
}
