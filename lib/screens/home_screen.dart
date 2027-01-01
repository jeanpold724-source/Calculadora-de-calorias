import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/food_entry.dart';
import '../providers/food_log_provider.dart';
import '../providers/nutrition_targets_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/selected_date_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/food_entry_tile.dart';
import '../widgets/overall_progress_bar.dart';
import '../widgets/remaining_macros_card.dart';
import '../widgets/week_selector_bar.dart';
import 'profile_screen.dart';
import 'scan_food_screen.dart';

/// Pantalla principal con selector semanal, macros restantes, comidas y progreso general (RF4-RF7).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _formatHeaderDate(DateTime date) {
    final today = NutritionConstants.dateOnly(DateTime.now());
    final formatted = DateFormat('EEE, d MMM', 'es').format(date);
    final capitalized = formatted[0].toUpperCase() + formatted.substring(1);
    return date == today ? 'Hoy · $capitalized' : capitalized;
  }

  void _showMealIngredientsSheet(BuildContext context, FoodEntry entry) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderSubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.name,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: colors.inkPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.calories.round()} kcal',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: colors.inkPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Proteína ${entry.proteinG.round()}g · Carbos ${entry.carbsG.round()}g · Grasas ${entry.fatG.round()}g',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ingredientes por porción',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.inkPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (entry.ingredients.isEmpty)
                  Text(
                    'Esta comida no tiene ingredientes desglosados.',
                    style: TextStyle(fontSize: 13, color: colors.inkSecondary),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: entry.ingredients.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final item = entry.ingredients[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.surfaceMuted,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: colors.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item.portion} · P ${item.proteinG.round()}g · C ${item.carbsG.round()}g · G ${item.fatG.round()}g',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${item.calories.round()} kcal',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: colors.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final brightness = Theme.of(context).brightness;
    final profile = ref.watch(profileProvider).valueOrNull;
    final targets = ref.watch(nutritionTargetsProvider);
    final summary = ref.watch(dailyMacroSummaryProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final foodLogAsync = ref.watch(foodLogProvider);

    if (profile == null || targets == null || summary == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Caloria'),
            Text(
              _formatHeaderDate(selectedDate),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: colors.inkSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('theme_toggle_button'),
            tooltip: brightness == Brightness.dark
                ? 'Cambiar a modo claro'
                : 'Cambiar a modo oscuro',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggleLightDark(brightness);
            },
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              side: BorderSide(color: colors.borderSubtle),
            ),
            icon: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              key: const Key('profile_button'),
              tooltip: 'Mi perfil y metas',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
              style: IconButton.styleFrom(
                backgroundColor: colors.surface,
                side: BorderSide(color: colors.borderSubtle),
              ),
              icon: const Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          const WeekSelectorBar(),
          if (targets.isAggressiveGoal && targets.warningMessage != null) ...[
            const SizedBox(height: 12),
            _AggressiveGoalBanner(
              message: targets.warningMessage!,
              onAdjustTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 14),
          RemainingMacrosCard(summary: summary),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Comidas registradas',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: colors.inkPrimary,
                ),
              ),
              const SizedBox(width: 8),
              foodLogAsync.when(
                data: (entries) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${entries.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ScanFoodScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Agregar'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          foodLogAsync.when(
            data: (entries) {
              if (entries.isEmpty) {
                return _EmptyMealsCard(
                  onAddTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ScanFoodScreen(),
                      ),
                    );
                  },
                );
              }
              return Column(
                children: entries
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: FoodEntryTile(
                          entry: entry,
                          onTap: entry.ingredients.isEmpty
                              ? null
                              : () => _showMealIngredientsSheet(context, entry),
                          onDelete: () async {
                            await ref
                                .read(foodLogProvider.notifier)
                                .deleteFoodEntry(entry.id);
                          },
                        ),
                      ),
                    )
                    .toList(),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, _) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.dangerColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text('No se pudieron cargar las comidas: $err'),
            ),
          ),
          const SizedBox(height: 12),
          OverallProgressBar(profile: profile),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_food_fab'),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ScanFoodScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Registrar comida',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _AggressiveGoalBanner extends StatelessWidget {
  const _AggressiveGoalBanner({
    required this.message,
    required this.onAdjustTap,
  });

  final String message;
  final VoidCallback onAdjustTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warningColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.warningColor.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: colors.carbsColor,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.inkPrimary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: onAdjustTap,
                  child: Text(
                    'Ajustar fecha en Perfil →',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: colors.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMealsCard extends StatelessWidget {
  const _EmptyMealsCard({required this.onAddTap});

  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.camera_alt_outlined,
              color: colors.inkPrimary,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sin comidas registradas este día',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: colors.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Escanea tu plato con IA o ingresa los valores manualmente.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colors.inkSecondary,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onAddTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Registrar primera comida'),
          ),
        ],
      ),
    );
  }
}
