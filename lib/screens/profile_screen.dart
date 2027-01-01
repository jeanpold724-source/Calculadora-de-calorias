import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/nutrition_targets.dart';
import '../models/user_profile.dart';
import '../providers/profile_provider.dart';
import '../providers/theme_provider.dart';
import '../services/nutrition_calculator.dart';
import '../widgets/cal_ai_pickers.dart';

/// Gestión de perfil con selectores visuales estilo Cal AI, modo oscuro y recálculo reactivo (RF7).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late double _currentWeightKg;
  late double _targetWeightKg;
  late int _age;
  late int _heightCm;
  late ActivityLevel _activityLevel;
  late GoalType _goalType;
  late DateTime _targetDate;

  bool _initialized = false;
  bool _isSaving = false;

  void _initFromProfile(UserProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _currentWeightKg = profile.currentWeightKg;
    _targetWeightKg = profile.targetWeightKg;
    _age = profile.age;
    _heightCm = profile.heightCm.round();
    _activityLevel = profile.activityLevel;
    _goalType = profile.goalType;
    _targetDate = profile.targetDate;
  }

  NutritionTargets _buildPreviewTargets(UserProfile base) {
    final effectiveTargetWeight =
        _goalType == GoalType.maintain ? _currentWeightKg : _targetWeightKg;
    final preview = base.copyWith(
      age: _age,
      heightCm: _heightCm.toDouble(),
      currentWeightKg: _currentWeightKg,
      targetWeightKg: effectiveTargetWeight,
      activityLevel: _activityLevel,
      goalType: _goalType,
      targetDate: _targetDate,
    );
    return NutritionCalculator.calculateTargets(preview);
  }

  Future<void> _openWeightSheet({required bool isTarget}) async {
    final isLose = _goalType == GoalType.lose;
    final minKg = isTarget && !isLose
        ? math.min(219.0, _currentWeightKg + 0.5)
        : 30.0;
    final maxKg = isTarget && isLose
        ? math.max(31.0, _currentWeightKg - 0.5)
        : 220.0;
    double tempKg =
        (isTarget ? _targetWeightKg : _currentWeightKg).clamp(minKg, maxKg);

    final picked = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SheetHandle(),
                    const SizedBox(height: 16),
                    CalAiWeightRuler(
                      caption: isTarget ? 'Peso objetivo' : 'Peso actual',
                      valueKg: tempKg,
                      minKg: minKg,
                      maxKg: maxKg,
                      onChangedKg: (kg) {
                        setModalState(() => tempKg = kg);
                      },
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(tempKg),
                      child: const Text('Aplicar'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isTarget) {
          _targetWeightKg = picked;
        } else {
          _currentWeightKg = picked;
          if (_goalType == GoalType.maintain) {
            _targetWeightKg = picked;
          } else if (_goalType == GoalType.lose && _targetWeightKg >= picked) {
            _targetWeightKg = math.max(30.0, picked - 2.0);
          } else if (_goalType == GoalType.gain && _targetWeightKg <= picked) {
            _targetWeightKg = math.min(220.0, picked + 2.0);
          }
        }
      });
    }
  }

  Future<void> _openAgeSheet() async {
    int tempAge = _age.clamp(14, 100);
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetHandle(),
                const SizedBox(height: 12),
                Text(
                  'Edad',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.colors.inkPrimary,
                  ),
                ),
                CalAiWheelPicker(
                  itemCount: 87,
                  initialIndex: tempAge - 14,
                  height: 220,
                  labelBuilder: (i) => '${14 + i} años',
                  onSelectedItemChanged: (i) => tempAge = 14 + i,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.of(sheetCtx).pop(tempAge),
                  child: const Text('Aplicar'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) setState(() => _age = picked);
  }

  Future<void> _openHeightSheet() async {
    int tempCm = _heightCm.clamp(120, 225);
    bool useCm = true;
    String formatFtIn(int cm) {
      final totalInches = (cm / 2.54).round();
      return '${totalInches ~/ 12} ft ${totalInches % 12} in';
    }

    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SheetHandle(),
                    const SizedBox(height: 12),
                    Text(
                      'Altura',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: context.colors.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CalAiUnitSwitch(
                      leftLabel: 'ft, in',
                      rightLabel: 'cm',
                      isRightSelected: useCm,
                      onChanged: (v) => setModalState(() => useCm = v),
                    ),
                    CalAiWheelPicker(
                      itemCount: 106,
                      initialIndex: tempCm - 120,
                      height: 220,
                      labelBuilder: (i) {
                        final cm = 120 + i;
                        return useCm ? '$cm cm' : formatFtIn(cm);
                      },
                      onSelectedItemChanged: (i) => tempCm = 120 + i,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(tempCm),
                      child: const Text('Aplicar'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (picked != null) setState(() => _heightCm = picked);
  }

  Future<void> _openActivitySheet() async {
    int dotsFor(ActivityLevel level) => switch (level) {
          ActivityLevel.sedentary => 1,
          ActivityLevel.light => 2,
          ActivityLevel.moderate => 3,
          ActivityLevel.active => 4,
          ActivityLevel.veryActive => 6,
        };

    final picked = await showModalBottomSheet<ActivityLevel>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetHandle(),
                const SizedBox(height: 14),
                Text(
                  'Nivel de actividad',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.colors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                ...ActivityLevel.values.map((level) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CalAiChoiceCard(
                      selected: _activityLevel == level,
                      title: level.label,
                      subtitle: level.description,
                      leading: ActivityDotsGlyph(dotCount: dotsFor(level)),
                      onTap: () => Navigator.of(sheetCtx).pop(level),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) setState(() => _activityLevel = picked);
  }

  Future<void> _pickTargetDate(UserProfile base) async {
    final minDate = base.startDate.add(const Duration(days: 1));
    final initial = _targetDate.isBefore(minDate) ? minDate : _targetDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      helpText: 'Actualizar fecha objetivo',
    );
    if (picked != null) {
      setState(() => _targetDate = NutritionConstants.dateOnly(picked));
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final effectiveTarget =
          _goalType == GoalType.maintain ? _currentWeightKg : _targetWeightKg;
      await ref.read(profileProvider.notifier).updateProfile(
            currentWeightKg: _currentWeightKg,
            targetWeightKg: effectiveTarget,
            activityLevel: _activityLevel,
            goalType: _goalType,
            targetDate: _targetDate,
            age: _age,
            heightCm: _heightCm.toDouble(),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil y metas nutricionales actualizados'),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    _initFromProfile(profile);
    final preview = _buildPreviewTargets(profile);
    final weightLogsAsync = ref.watch(weightLogsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final dateFmt = DateFormat('dd MMM yyyy', 'es');

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil y metas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.ctaBackground,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cálculo diario actualizado',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.ctaForeground.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${preview.targetCalories} kcal',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: colors.ctaForeground,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'TMB ${preview.bmr.round()} · TDEE ${preview.tdee.round()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.ctaForeground.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'P ${preview.proteinG}g · C ${preview.carbsG}g · G ${preview.fatG}g',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: colors.ctaForeground,
                  ),
                ),
                if (preview.isAggressiveGoal &&
                    preview.warningMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.warningColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preview.warningMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.ctaForeground,
                            height: 1.35,
                          ),
                        ),
                        if (preview.suggestedTargetDate != null) ...[
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _targetDate = preview.suggestedTargetDate!;
                              });
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: colors.warningColor,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            child: const Text(
                              'Aplicar fecha recomendada',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _MetricTapCard(
                  key: const Key('edit_current_weight_card'),
                  icon: Icons.monitor_weight_outlined,
                  label: 'Peso actual',
                  value: '${_currentWeightKg.toStringAsFixed(1)} kg',
                  onTap: () => _openWeightSheet(isTarget: false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTapCard(
                  key: const Key('edit_target_weight_card'),
                  icon: Icons.flag_outlined,
                  label: 'Peso objetivo',
                  value: _goalType == GoalType.maintain
                      ? '${_currentWeightKg.toStringAsFixed(1)} kg'
                      : '${_targetWeightKg.toStringAsFixed(1)} kg',
                  enabled: _goalType != GoalType.maintain,
                  onTap: () => _openWeightSheet(isTarget: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTapCard(
                  key: const Key('edit_age_card'),
                  icon: Icons.cake_outlined,
                  label: 'Edad',
                  value: '$_age años',
                  onTap: _openAgeSheet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTapCard(
                  key: const Key('edit_height_card'),
                  icon: Icons.height_rounded,
                  label: 'Altura',
                  value: '$_heightCm cm',
                  onTap: _openHeightSheet,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Meta',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<GoalType>(
            segments: GoalType.values
                .map(
                  (g) => ButtonSegment<GoalType>(
                    value: g,
                    label: Text(
                      g == GoalType.lose
                          ? 'Bajar'
                          : g == GoalType.maintain
                              ? 'Mantener'
                              : 'Subir',
                    ),
                  ),
                )
                .toList(),
            selected: {_goalType},
            onSelectionChanged: (selection) {
              setState(() {
                _goalType = selection.first;
                if (_goalType == GoalType.maintain) {
                  _targetWeightKg = _currentWeightKg;
                } else if (_goalType == GoalType.lose &&
                    _targetWeightKg >= _currentWeightKg) {
                  _targetWeightKg = math.max(30.0, _currentWeightKg - 4.0);
                } else if (_goalType == GoalType.gain &&
                    _targetWeightKg <= _currentWeightKg) {
                  _targetWeightKg = math.min(220.0, _currentWeightKg + 4.0);
                }
              });
            },
          ),
          const SizedBox(height: 14),
          _MetricTapCard(
            icon: Icons.directions_run_rounded,
            label: 'Nivel de actividad',
            value: '${_activityLevel.label} · ${_activityLevel.description}',
            onTap: _openActivitySheet,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.event_rounded, size: 20, color: colors.inkPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fecha objetivo',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.inkSecondary,
                        ),
                      ),
                      Text(
                        dateFmt.format(_targetDate),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: colors.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _targetDate = NutritionCalculator.suggestTargetDate(
                        currentWeightKg: _currentWeightKg,
                        targetWeightKg: _targetWeightKg,
                        goalType: _goalType,
                      );
                    });
                  },
                  child: const Text('0.5 kg/sem'),
                ),
                OutlinedButton(
                  onPressed: () => _pickTargetDate(profile),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Editar'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Apariencia',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_rounded, size: 17),
                label: Text('Sistema'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_rounded, size: 17),
                label: Text('Claro'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_rounded, size: 17),
                label: Text('Oscuro'),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) {
              ref.read(themeModeProvider.notifier).setThemeMode(selection.first);
            },
          ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('save_profile_btn'),
            onPressed: _isSaving ? null : _saveChanges,
            child: _isSaving
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: colors.ctaForeground,
                    ),
                  )
                : const Text('Guardar cambios'),
          ),
          const SizedBox(height: 24),
          Text(
            'Historial de peso',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
            ),
          ),
          const SizedBox(height: 8),
          weightLogsAsync.when(
            data: (logs) {
              if (logs.isEmpty) {
                return Text(
                  'Aún no hay registros adicionales de peso.',
                  style: TextStyle(color: colors.inkSecondary),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Column(
                  children: logs.take(8).map((log) {
                    final parsedDate = NutritionConstants.parseDateIso(
                      log.recordedAt,
                    );
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.monitor_weight_outlined,
                        size: 20,
                        color: colors.inkPrimary,
                      ),
                      title: Text(
                        '${log.weightKg.toStringAsFixed(1)} kg',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.inkPrimary,
                        ),
                      ),
                      trailing: Text(
                        dateFmt.format(parsedDate),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.inkSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error cargando historial: $e'),
          ),
        ],
      ),
    );
  }
}

class _MetricTapCard extends StatelessWidget {
  const _MetricTapCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.surfaceMuted,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: colors.inkPrimary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: colors.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (enabled)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.inkSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: context.colors.borderSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
