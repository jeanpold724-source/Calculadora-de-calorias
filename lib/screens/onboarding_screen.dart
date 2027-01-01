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

/// Flujo paso a paso estilo Cal AI en español sin campos de texto manuales (RF1-RF3).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _minAge = 14;
  static const int _maxAge = 100;
  static const int _minHeightCm = 120;
  static const int _maxHeightCm = 225;

  int _stepIndex = 0;

  Sex? _sex;
  int _age = 26;
  int _heightCm = 170;
  bool _heightInCm = true;
  double _currentWeightKg = 74.0;
  GoalType _goalType = GoalType.lose;
  double _targetWeightKg = 68.0;
  ActivityLevel _activityLevel = ActivityLevel.moderate;

  late DateTime _startDate;
  late DateTime _targetDate;
  bool _manualDatePicked = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _startDate = NutritionConstants.dateOnly(DateTime.now());
    _targetDate = NutritionCalculator.suggestTargetDate(
      currentWeightKg: _currentWeightKg,
      targetWeightKg: _targetWeightKg,
      goalType: _goalType,
      fromDate: _startDate,
    );
  }

  List<_OnboardingStep> get _activeSteps {
    return [
      _OnboardingStep.sex,
      _OnboardingStep.age,
      _OnboardingStep.height,
      _OnboardingStep.currentWeight,
      _OnboardingStep.goal,
      if (_goalType != GoalType.maintain) _OnboardingStep.targetWeight,
      _OnboardingStep.activity,
      _OnboardingStep.timeline,
    ];
  }

  _OnboardingStep get _currentStep => _activeSteps[_stepIndex];

  bool get _canContinue {
    if (_currentStep == _OnboardingStep.sex) {
      return _sex != null;
    }
    return true;
  }

  void _syncTargetDateForPace(double weeklyPaceKg) {
    final diff = (_currentWeightKg - _targetWeightKg).abs();
    if (_goalType == GoalType.maintain || diff < 0.1) {
      _targetDate = _startDate.add(const Duration(days: 30));
    } else {
      final days = ((diff / weeklyPaceKg) * 7).ceil();
      _targetDate = _startDate.add(Duration(days: math.max(7, days)));
    }
    _manualDatePicked = false;
  }

  void _nextStep() {
    if (!_canContinue) return;
    if (_stepIndex < _activeSteps.length - 1) {
      setState(() {
        _stepIndex++;
      });
    } else {
      _submit();
    }
  }

  void _prevStep() {
    if (_stepIndex > 0) {
      setState(() {
        _stepIndex--;
      });
    }
  }

  void _onGoalSelected(GoalType goal) {
    setState(() {
      _goalType = goal;
      if (goal == GoalType.maintain) {
        _targetWeightKg = _currentWeightKg;
      } else if (goal == GoalType.lose && _targetWeightKg >= _currentWeightKg) {
        _targetWeightKg = math.max(35.0, _currentWeightKg - 5.0);
      } else if (goal == GoalType.gain && _targetWeightKg <= _currentWeightKg) {
        _targetWeightKg = math.min(200.0, _currentWeightKg + 5.0);
      }
      if (!_manualDatePicked) {
        _syncTargetDateForPace(NutritionConstants.defaultWeeklyPaceKg);
      }
    });
  }

  NutritionTargets _buildPreview() {
    final effectiveTargetWeight =
        _goalType == GoalType.maintain ? _currentWeightKg : _targetWeightKg;
    final previewProfile = UserProfile(
      id: 'preview',
      sex: _sex ?? Sex.male,
      age: _age,
      heightCm: _heightCm.toDouble(),
      initialWeightKg: _currentWeightKg,
      currentWeightKg: _currentWeightKg,
      targetWeightKg: effectiveTargetWeight,
      activityLevel: _activityLevel,
      goalType: _goalType,
      startDate: _startDate,
      targetDate: _targetDate,
      updatedAt: DateTime.now().toUtc(),
    );
    return NutritionCalculator.calculateTargets(previewProfile);
  }

  Future<void> _pickTargetDate() async {
    final minDate = _startDate.add(const Duration(days: 1));
    final initial = _targetDate.isBefore(minDate) ? minDate : _targetDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: _startDate.add(const Duration(days: 365 * 3)),
      helpText: 'Selecciona tu fecha objetivo',
    );
    if (picked != null) {
      setState(() {
        _manualDatePicked = true;
        _targetDate = NutritionConstants.dateOnly(picked);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final finalTargetWeight =
          _goalType == GoalType.maintain ? _currentWeightKg : _targetWeightKg;
      await ref.read(profileProvider.notifier).createProfile(
            sex: _sex ?? Sex.male,
            age: _age,
            heightCm: _heightCm.toDouble(),
            currentWeightKg: _currentWeightKg,
            targetWeightKg: finalTargetWeight,
            activityLevel: _activityLevel,
            goalType: _goalType,
            startDate: _startDate,
            targetDate: _targetDate,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar el perfil: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final brightness = Theme.of(context).brightness;
    final steps = _activeSteps;
    final progress = (_stepIndex + 1) / steps.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: _stepIndex > 0
                        ? IconButton(
                            onPressed: _prevStep,
                            style: IconButton.styleFrom(
                              backgroundColor: colors.surfaceMuted,
                              foregroundColor: colors.inkPrimary,
                            ),
                            icon: const Icon(Icons.arrow_back_rounded, size: 20),
                          )
                        : IconButton(
                            tooltip: 'Cambiar tema claro/oscuro',
                            onPressed: () {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .toggleLightDark(brightness);
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: colors.surfaceMuted,
                              foregroundColor: colors.inkPrimary,
                            ),
                            icon: Icon(
                              brightness == Brightness.dark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              size: 20,
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: colors.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_stepIndex + 1}/${steps.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_currentStep),
                    child: _buildStepBody(context),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: FilledButton(
                key: const Key('onboarding_continue_btn'),
                onPressed: _canContinue && !_isSaving ? _nextStep : null,
                style: FilledButton.styleFrom(
                  disabledBackgroundColor: colors.surfaceMuted,
                  disabledForegroundColor: colors.inkSecondary,
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colors.ctaForeground,
                        ),
                      )
                    : Text(
                        _stepIndex == steps.length - 1
                            ? 'Calcular y comenzar'
                            : 'Continuar',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody(BuildContext context) {
    return switch (_currentStep) {
      _OnboardingStep.sex => _buildSexStep(context),
      _OnboardingStep.age => _buildAgeStep(context),
      _OnboardingStep.height => _buildHeightStep(context),
      _OnboardingStep.currentWeight => _buildCurrentWeightStep(context),
      _OnboardingStep.goal => _buildGoalStep(context),
      _OnboardingStep.targetWeight => _buildTargetWeightStep(context),
      _OnboardingStep.activity => _buildActivityStep(context),
      _OnboardingStep.timeline => _buildTimelineStep(context),
    };
  }

  Widget _stepHeader(BuildContext context, String title, String subtitle) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            height: 1.15,
            color: colors.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14.5,
            color: colors.inkSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildSexStep(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          'Elige tu sexo',
          'Esto ayuda a personalizar tu cálculo metabólico basal.',
        ),
        const Spacer(),
        CalAiChoiceCard(
          selected: _sex == Sex.male,
          title: 'Hombre',
          leading: Icon(Icons.male_rounded, color: colors.inkPrimary, size: 22),
          onTap: () => setState(() => _sex = Sex.male),
        ),
        const SizedBox(height: 14),
        CalAiChoiceCard(
          selected: _sex == Sex.female,
          title: 'Mujer',
          leading:
              Icon(Icons.female_rounded, color: colors.inkPrimary, size: 22),
          onTap: () => setState(() => _sex = Sex.female),
        ),
        const Spacer(flex: 2),
      ],
    );
  }

  Widget _buildAgeStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu edad?',
          'Desliza la rueda para elegir tu edad actual.',
        ),
        Expanded(
          child: Center(
            child: CalAiWheelPicker(
              itemCount: _maxAge - _minAge + 1,
              initialIndex: _age - _minAge,
              pillWidth: 180,
              labelBuilder: (index) => '${_minAge + index} años',
              onSelectedItemChanged: (index) {
                setState(() => _age = _minAge + index);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeightStep(BuildContext context) {
    String formatFeetInches(int cm) {
      final totalInches = (cm / 2.54).round();
      final feet = totalInches ~/ 12;
      final inches = totalInches % 12;
      return '$feet ft $inches in';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu altura?',
          'Se tomará en cuenta al calcular tus metas diarias.',
        ),
        const SizedBox(height: 28),
        Center(
          child: CalAiUnitSwitch(
            leftLabel: 'ft, in',
            rightLabel: 'cm',
            isRightSelected: _heightInCm,
            onChanged: (useCm) => setState(() => _heightInCm = useCm),
          ),
        ),
        Expanded(
          child: Center(
            child: CalAiWheelPicker(
              itemCount: _maxHeightCm - _minHeightCm + 1,
              initialIndex: _heightCm - _minHeightCm,
              pillWidth: 180,
              labelBuilder: (index) {
                final cm = _minHeightCm + index;
                return _heightInCm ? '$cm cm' : formatFeetInches(cm);
              },
              onSelectedItemChanged: (index) {
                setState(() => _heightCm = _minHeightCm + index);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentWeightStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu peso actual?',
          'Desliza la regla o usa los botones para ajustarlo.',
        ),
        Expanded(
          child: Center(
            child: CalAiWeightRuler(
              caption: 'Peso actual',
              valueKg: _currentWeightKg,
              onChangedKg: (kg) {
                setState(() {
                  _currentWeightKg = kg;
                  if (_goalType == GoalType.maintain) {
                    _targetWeightKg = kg;
                  } else if (_goalType == GoalType.lose &&
                      _targetWeightKg >= kg) {
                    _targetWeightKg = math.max(30.0, kg - 4.0);
                  } else if (_goalType == GoalType.gain &&
                      _targetWeightKg <= kg) {
                    _targetWeightKg = math.min(220.0, kg + 4.0);
                  }
                  if (!_manualDatePicked) {
                    _syncTargetDateForPace(
                      NutritionConstants.defaultWeeklyPaceKg,
                    );
                  }
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalStep(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu objetivo?',
          'Ajustaremos tus calorías y macros automáticamente.',
        ),
        const Spacer(),
        CalAiChoiceCard(
          selected: _goalType == GoalType.lose,
          title: GoalType.lose.label,
          subtitle: GoalType.lose.description,
          leading: Icon(
            Icons.trending_down_rounded,
            color: colors.inkPrimary,
            size: 22,
          ),
          onTap: () => _onGoalSelected(GoalType.lose),
        ),
        const SizedBox(height: 12),
        CalAiChoiceCard(
          selected: _goalType == GoalType.maintain,
          title: GoalType.maintain.label,
          subtitle: GoalType.maintain.description,
          leading:
              Icon(Icons.balance_rounded, color: colors.inkPrimary, size: 22),
          onTap: () => _onGoalSelected(GoalType.maintain),
        ),
        const SizedBox(height: 12),
        CalAiChoiceCard(
          selected: _goalType == GoalType.gain,
          title: GoalType.gain.label,
          subtitle: GoalType.gain.description,
          leading: Icon(
            Icons.trending_up_rounded,
            color: colors.inkPrimary,
            size: 22,
          ),
          onTap: () => _onGoalSelected(GoalType.gain),
        ),
        const Spacer(flex: 2),
      ],
    );
  }

  Widget _buildTargetWeightStep(BuildContext context) {
    final colors = context.colors;
    final isLose = _goalType == GoalType.lose;
    final minTarget = isLose ? 30.0 : math.min(219.0, _currentWeightKg + 0.5);
    final maxTarget = isLose ? math.max(31.0, _currentWeightKg - 0.5) : 220.0;
    final clampedTarget = _targetWeightKg.clamp(minTarget, maxTarget);
    final delta = (clampedTarget - _currentWeightKg).abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu peso objetivo?',
          isLose
              ? 'Elige un peso saludable menor a tu peso actual (${_currentWeightKg.toStringAsFixed(1)} kg).'
              : 'Elige tu meta de peso superior a tu peso actual (${_currentWeightKg.toStringAsFixed(1)} kg).',
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isLose
                  ? 'Meta: -${delta.toStringAsFixed(1)} kg'
                  : 'Meta: +${delta.toStringAsFixed(1)} kg',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.inkPrimary,
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: CalAiWeightRuler(
              caption: 'Peso objetivo',
              valueKg: clampedTarget,
              minKg: minTarget,
              maxKg: maxTarget,
              onChangedKg: (kg) {
                setState(() {
                  _targetWeightKg = kg;
                  if (!_manualDatePicked) {
                    _syncTargetDateForPace(
                      NutritionConstants.defaultWeeklyPaceKg,
                    );
                  }
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityStep(BuildContext context) {
    int dotsFor(ActivityLevel level) => switch (level) {
          ActivityLevel.sedentary => 1,
          ActivityLevel.light => 2,
          ActivityLevel.moderate => 3,
          ActivityLevel.active => 4,
          ActivityLevel.veryActive => 6,
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          context,
          '¿Cuál es tu nivel de actividad?',
          'Esto se usa para calibrar tu gasto energético diario.',
        ),
        const SizedBox(height: 18),
        Expanded(
          child: ListView.separated(
            itemCount: ActivityLevel.values.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final level = ActivityLevel.values[index];
              return CalAiChoiceCard(
                selected: _activityLevel == level,
                title: level.label,
                subtitle: level.description,
                leading: ActivityDotsGlyph(dotCount: dotsFor(level)),
                onTap: () => setState(() => _activityLevel = level),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineStep(BuildContext context) {
    final colors = context.colors;
    final dateFmt = DateFormat('dd MMM yyyy', 'es');
    final preview = _buildPreview();
    final totalDays = _targetDate.difference(_startDate).inDays.clamp(1, 9999);

    return ListView(
      children: [
        _stepHeader(
          context,
          'Tu plan personalizado',
          'Revisa el ritmo estimado o elige una fecha objetivo en el calendario.',
        ),
        const SizedBox(height: 20),
        if (_goalType != GoalType.maintain) ...[
          Text(
            'Ritmo semanal recomendado',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _PaceOptionChip(
                label: 'Suave\n0.25 kg/sem',
                onTap: () => setState(() => _syncTargetDateForPace(0.25)),
              ),
              const SizedBox(width: 8),
              _PaceOptionChip(
                label: 'Óptimo\n0.5 kg/sem',
                highlighted: !_manualDatePicked,
                onTap: () => setState(() => _syncTargetDateForPace(0.5)),
              ),
              const SizedBox(width: 8),
              _PaceOptionChip(
                label: 'Rápido\n0.75 kg/sem',
                onTap: () => setState(() => _syncTargetDateForPace(0.75)),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: colors.inkPrimary,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inicio: ${dateFmt.format(_startDate)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Meta: ${dateFmt.format(_targetDate)} ($totalDays días)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: _pickTargetDate,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Calendario'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.ctaBackground,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tu meta diaria calculada',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.ctaForeground.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${preview.targetCalories} kcal / día',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: colors.ctaForeground,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _PreviewMacroBadge(
                    label: 'Proteína',
                    value: '${preview.proteinG}g',
                    color: colors.proteinColor,
                    foreground: colors.ctaForeground,
                  ),
                  const SizedBox(width: 8),
                  _PreviewMacroBadge(
                    label: 'Carbos',
                    value: '${preview.carbsG}g',
                    color: colors.carbsColor,
                    foreground: colors.ctaForeground,
                  ),
                  const SizedBox(width: 8),
                  _PreviewMacroBadge(
                    label: 'Grasas',
                    value: '${preview.fatG}g',
                    color: colors.fatColor,
                    foreground: colors.ctaForeground,
                  ),
                ],
              ),
              if (preview.isAggressiveGoal &&
                  preview.warningMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.warningColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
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
                              _manualDatePicked = true;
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
      ],
    );
  }
}

enum _OnboardingStep {
  sex,
  age,
  height,
  currentWeight,
  goal,
  targetWeight,
  activity,
  timeline,
}

class _PaceOptionChip extends StatelessWidget {
  const _PaceOptionChip({
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? colors.inkPrimary : colors.borderSubtle,
              width: highlighted ? 1.6 : 1.0,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
              height: 1.25,
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewMacroBadge extends StatelessWidget {
  const _PreviewMacroBadge({
    required this.label,
    required this.value,
    required this.color,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: foreground.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
