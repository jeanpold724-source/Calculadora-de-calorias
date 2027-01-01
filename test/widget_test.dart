import 'package:caloria_tracker/core/constants/nutrition_constants.dart';
import 'package:caloria_tracker/data/repositories/food_repository.dart';
import 'package:caloria_tracker/data/repositories/profile_repository.dart';
import 'package:caloria_tracker/main.dart';
import 'package:caloria_tracker/models/food_entry.dart';
import 'package:caloria_tracker/models/user_profile.dart';
import 'package:caloria_tracker/models/weight_log.dart';
import 'package:caloria_tracker/providers/repository_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _InMemoryProfileRepository implements ProfileRepository {
  UserProfile? _profile;
  final List<WeightLog> _weightLogs = [];

  @override
  Future<UserProfile?> getActiveProfile() async => _profile;

  @override
  Future<void> saveProfile(
    UserProfile profile, {
    WeightLog? initialWeightLog,
  }) async {
    _profile = profile;
    if (initialWeightLog != null) {
      _weightLogs.insert(0, initialWeightLog);
    }
  }

  @override
  Future<void> updateProfile(
    UserProfile profile, {
    WeightLog? newWeightLog,
  }) async {
    _profile = profile;
    if (newWeightLog != null) {
      _weightLogs.insert(0, newWeightLog);
    }
  }

  @override
  Future<List<WeightLog>> getWeightLogs(String userId) async {
    return _weightLogs.where((log) => log.userId == userId).toList();
  }

  @override
  Future<void> addWeightLog(WeightLog log) async {
    _weightLogs.insert(0, log);
  }
}

class _InMemoryFoodRepository implements FoodRepository {
  final List<FoodEntry> _entries = [];

  @override
  Future<List<FoodEntry>> getEntriesByDate({
    required String userId,
    required String entryDate,
  }) async {
    return _entries
        .where((e) => e.userId == userId && e.entryDate == entryDate)
        .toList();
  }

  @override
  Future<void> addEntry(FoodEntry entry) async {
    _entries.insert(0, entry);
  }

  @override
  Future<void> updateEntry(FoodEntry entry) async {
    final idx = _entries.indexWhere((e) => e.id == entry.id);
    if (idx != -1) {
      _entries[idx] = entry;
    }
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    _entries.removeWhere((e) => e.id == entryId);
  }
}

Future<void> _scrollToAndEnsure(
  WidgetTester tester,
  Finder finder, {
  double delta = 300,
}) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  testWidgets(
    'Flujo completo: Onboarding visual -> Modo oscuro -> Comida con ingredientes -> Editar peso con regla',
    (WidgetTester tester) async {
      final profileRepo = _InMemoryProfileRepository();
      final foodRepo = _InMemoryFoodRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(profileRepo),
            foodRepositoryProvider.overrideWithValue(foodRepo),
          ],
          child: const CaloriaApp(),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Onboarding paso 1: Sexo
      expect(find.text('Elige tu sexo'), findsOneWidget);
      await tester.tap(find.text('Hombre'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 2: Edad (rueda visual)
      expect(find.text('¿Cuál es tu edad?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 3: Altura (rueda visual + selector unidades)
      expect(find.text('¿Cuál es tu altura?'), findsOneWidget);
      expect(find.text('ft, in'), findsOneWidget);
      expect(find.text('cm'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 4: Peso actual (regla deslizante)
      expect(find.text('¿Cuál es tu peso actual?'), findsOneWidget);
      expect(find.text('74.0 kg', findRichText: true), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('74.5 kg', findRichText: true), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 5: Meta
      expect(find.text('¿Cuál es tu objetivo?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 6: Peso objetivo (regla deslizante)
      expect(find.text('¿Cuál es tu peso objetivo?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 7: Actividad
      expect(find.text('¿Cuál es tu nivel de actividad?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // Paso 8: Resumen y fecha objetivo
      expect(find.text('Tu plan personalizado'), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_continue_btn')));
      await tester.pumpAndSettle();

      // 2. Transición a HomeScreen
      expect(find.text('Caloria'), findsOneWidget);
      expect(find.text('Lun'), findsOneWidget);
      expect(find.text('Balance de hoy'), findsOneWidget);

      // Probar alternancia de Modo Oscuro desde AppBar
      expect(
        Theme.of(tester.element(find.text('Caloria'))).brightness,
        Brightness.light,
      );
      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Caloria'))).brightness,
        Brightness.dark,
      );

      // 3. Registrar comida con ingredientes en ScanFoodScreen
      await tester.tap(find.byKey(const Key('add_food_fab')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ingreso manual'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre del plato'),
        'Pollo con arroz',
      );
      await _scrollToAndEnsure(tester, find.text('Ingredientes'), delta: 220);
      await tester.tap(find.text('Agregar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ingrediente'),
        'Arroz blanco cocido',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Porción'),
        '1 taza (160 g)',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Calorías'),
        '210',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Prot (g)'),
        '4',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Carb (g)'),
        '45',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Grasa (g)'),
        '1',
      );

      await tester.tap(find.text('Guardar ingrediente'));
      await tester.pumpAndSettle();

      expect(find.text('Arroz blanco cocido'), findsOneWidget);
      expect(find.text('1 taza (160 g)'), findsOneWidget);

      final saveFoodBtn = find.text('Guardar comida');
      await _scrollToAndEnsure(tester, saveFoodBtn, delta: 200);
      await tester.tap(saveFoodBtn);
      await tester.pumpAndSettle();

      await _scrollToAndEnsure(tester, find.text('Pollo con arroz'), delta: 200);
      expect(find.text('Pollo con arroz'), findsOneWidget);
      expect(find.text('1 ingred.'), findsOneWidget);

      // Tocar el alimento abre el detalle de ingredientes
      await tester.tap(find.text('Pollo con arroz'));
      await tester.pumpAndSettle();
      expect(find.text('Ingredientes por porción'), findsOneWidget);
      expect(find.text('Arroz blanco cocido'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 4. Cambiar día en WeekSelectorBar
      await _scrollToAndEnsure(tester, find.text('Lun'), delta: -300);
      final today = NutritionConstants.dateOnly(DateTime.now());
      final otherWeekdayLabel = today.weekday == DateTime.monday ? 'Mar' : 'Lun';
      await tester.tap(find.text(otherWeekdayLabel));
      await tester.pumpAndSettle();
      expect(find.text('Pollo con arroz'), findsNothing);

      await _scrollToAndEnsure(tester, find.text('Hoy'), delta: -300);
      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();

      // 5. Editar peso actual en ProfileScreen usando el selector visual de regla
      await tester.tap(find.byKey(const Key('profile_button')));
      await tester.pumpAndSettle();

      expect(find.text('Perfil y metas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit_current_weight_card')));
      await tester.pumpAndSettle();

      // Incrementar +0.5 kg (74.5 -> 75.0)
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();

      expect(find.text('75.0 kg'), findsOneWidget);

      final saveProfileBtn = find.byKey(const Key('save_profile_btn'));
      await _scrollToAndEnsure(tester, saveProfileBtn, delta: 250);
      await tester.tap(saveProfileBtn);
      await tester.pumpAndSettle();

      expect(profileRepo._profile?.currentWeightKg, 75.0);
      expect(profileRepo._weightLogs.length, 2);
    },
  );
}
