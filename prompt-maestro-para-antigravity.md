# Especificación Técnica y Prompt de Desarrollo: App Calculadora de Calorías (Flutter)

Actúa como un desarrollador Senior de Flutter y Arquitecto de Software. Tu objetivo es construir un prototipo funcional, limpio y moderno de una aplicación móvil de **calculadora y seguimiento de calorías y macronutrientes**, inspirada visual y funcionalmente en **Cal AI** y **Fitia**.

La aplicación debe ser **directa y 100% funcional desde el primer segundo** (sin pantallas de relleno, sin encuestas de "¿dónde nos conociste?" ni textos promocionales innecesarios).

---

## 1. Stack Tecnológico y Arquitectura

* **Framework:** Flutter (Material 3, diseño limpio, minimalista, tarjetas con bordes redondeados y alto contraste tipo Cal AI / Fitia).
* **Gestión de Estado:** `flutter_riverpod` (para garantizar actualización reactiva en tiempo real en toda la app).
* **Base de Datos Local:** `sqflite` (SQLite).
* **Visión de Escalabilidad (CRÍTICO):** A futuro, la persistencia migrará a **PostgreSQL en la nube**. Por ello:
  1. Implementa el **Patrón Repositorio** (`abstract class ProfileRepository`, `abstract class FoodRepository`, etc.) separando la lógica de negocio de SQLite (`SqliteProfileRepository`, `SqliteFoodRepository`).
  2. Usa **UUID v4** (`TEXT`) para todas las claves primarias (nunca autoincrementales).
  3. Guarda todas las fechas en formato **ISO-8601** (`YYYY-MM-DD` para fechas de registro y `ISO-8601 UTC` para timestamps).
* **Variables de Entorno:** `flutter_dotenv` para gestionar las API Keys de IA sin exponerlas en el código fuente.

### Dependencias requeridas (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.6.1
  sqflite: ^2.4.1
  path: ^1.9.0
  uuid: ^4.5.1
  intl: ^0.19.0
  image_picker: ^1.1.2
  http: ^1.2.2
  flutter_dotenv: ^5.2.1
```

---

## 2. Estructura de Carpetas Obligatoria

```text
lib/
├── main.dart
├── core/
│   ├── constants/
│   │   └── nutrition_constants.dart
│   └── theme/
│       └── app_theme.dart
├── models/
│   ├── user_profile.dart
│   ├── nutrition_targets.dart
│   ├── food_entry.dart
│   └── weight_log.dart
├── data/
│   ├── local/
│   │   └── database_helper.dart
│   └── repositories/
│       ├── profile_repository.dart
│       ├── sqlite_profile_repository.dart
│       ├── food_repository.dart
│       └── sqlite_food_repository.dart
├── services/
│   ├── nutrition_calculator.dart
│   └── ai_food_service.dart
├── providers/
│   ├── repository_providers.dart
│   ├── profile_provider.dart
│   ├── nutrition_targets_provider.dart
│   ├── selected_date_provider.dart
│   └── food_log_provider.dart
├── screens/
│   ├── onboarding_screen.dart
│   ├── home_screen.dart
│   ├── scan_food_screen.dart
│   └── profile_screen.dart
└── widgets/
    ├── week_selector_bar.dart
    ├── remaining_macros_card.dart
    ├── food_entry_tile.dart
    └── overall_progress_bar.dart
```

---

## 3. Diseño de Base de Datos (SQLite compatible 1:1 con PostgreSQL)

Implementa `DatabaseHelper` con las siguientes 3 tablas exactas:

```sql
CREATE TABLE user_profiles (
  id TEXT PRIMARY KEY,
  sex TEXT NOT NULL,                 -- 'male' | 'female'
  age INTEGER NOT NULL,
  height_cm REAL NOT NULL,
  initial_weight_kg REAL NOT NULL,   -- Peso inicial al registrarse
  current_weight_kg REAL NOT NULL,   -- Peso actual editable
  target_weight_kg REAL NOT NULL,    -- Peso meta
  activity_level TEXT NOT NULL,      -- 'sedentary' | 'light' | 'moderate' | 'active' | 'very_active'
  goal_type TEXT NOT NULL,           -- 'lose' | 'maintain' | 'gain'
  start_date TEXT NOT NULL,          -- 'YYYY-MM-DD'
  target_date TEXT NOT NULL,         -- 'YYYY-MM-DD'
  updated_at TEXT NOT NULL           -- ISO-8601
);

CREATE TABLE food_entries (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  entry_date TEXT NOT NULL,          -- 'YYYY-MM-DD' (índice para filtrar por día)
  name TEXT NOT NULL,
  calories REAL NOT NULL,
  protein_g REAL NOT NULL,
  carbs_g REAL NOT NULL,
  fat_g REAL NOT NULL,
  source TEXT NOT NULL,              -- 'ai_photo' | 'manual'
  created_at TEXT NOT NULL,
  FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE
);

CREATE TABLE weight_logs (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  weight_kg REAL NOT NULL,
  recorded_at TEXT NOT NULL,         -- 'YYYY-MM-DD'
  FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE
);
```

> **Regla de arquitectura:** Las metas diarias de calorías y macronutrientes **NO** se almacenan en base de datos. Se calculan de forma derivada y reactiva en `nutritionTargetsProvider` a partir de `profileProvider`.

---

## 4. Motor de Cálculo Nutricional (`NutritionCalculator`)

Implementa estas ecuaciones exactas en Dart:

### 4.1. Tasa Metabólica Basal (Mifflin-St Jeor)

* **Hombres (`male`):** `(10 * currentWeightKg) + (6.25 * heightCm) - (5 * age) + 5`
* **Mujeres (`female`):** `(10 * currentWeightKg) + (6.25 * heightCm) - (5 * age) - 161`

### 4.2. Gasto Energético Total Diario (TDEE)

Multiplicar la TMB por el factor de actividad:

* `sedentary`: `1.2`
* `light`: `1.375`
* `moderate`: `1.55`
* `active`: `1.725`
* `very_active`: `1.9`

### 4.3. Ajuste por Meta y Fecha (`start_date` a `target_date`)

* Constante energética: `1 kg = 7700 kcal`.
* Calcular `daysTotal = targetDate.difference(startDate).inDays` (mínimo `1`).
* Si `goal_type == 'maintain'`: `targetCalories = tdee`.
* Si `goal_type == 'lose'`:
  * `kgDiff = (currentWeightKg - targetWeightKg).abs()`
  * `dailyDeficit = (kgDiff * 7700) / daysTotal`
  * `targetCalories = tdee - dailyDeficit`
* Si `goal_type == 'gain'`:
  * `kgDiff = (targetWeightKg - currentWeightKg).abs()`
  * `dailySurplus = (kgDiff * 7700) / daysTotal`
  * `targetCalories = tdee + dailySurplus`

### 4.4. Validaciones de Seguridad (Guardrails)

* Piso calórico mínimo: `1500 kcal` para hombres, `1200 kcal` para mujeres.
* Déficit máximo recomendado: `1000 kcal/día`.
* Si el cálculo cae por debajo del piso mínimo o supera `1000 kcal/día` de déficit:
  * Ajustar `targetCalories` al límite seguro.
  * Exponer una bandera `isAggressiveGoal` / `warningMessage` en `NutritionTargets` para mostrar una alerta visual al usuario y sugerir una fecha meta más realista.

### 4.5. Distribución de Macronutrientes

* **Proteínas:** `1.8 g/kg` de `currentWeightKg` (calorías = `proteinG * 4`).
* **Grasas:** `25%` de `targetCalories` dividido entre `9` (calorías = `fatG * 9`).
* **Carbohidratos:** `(targetCalories - (proteinKcal + fatKcal)) / 4` (si resultara negativo, acotar a `0`).
* Redondear todos los valores finales a enteros para la UI.

---

## 5. Servicio de Escaneo de Comidas con IA y Fallback (`AiFoodService`)

Crea un archivo `.env` en la raíz del proyecto (y asegúrate de incluir `.env` en `.gitignore` y registrarlo en `assets:` de `pubspec.yaml`):

```env
GEMINI_API_KEY=TU_API_KEY_DE_GEMINI
GROQ_API_KEY=TU_API_KEY_DE_GROQ
```

### Flujo de Análisis con Fallback Automático

1. Recibir la imagen desde cámara o galería (`image_picker`, reduciendo `maxWidth: 1024`, `imageQuality: 80` para minimizar latencia y consumo de tokens) y convertirla a Base64.
2. **Intento #1 (Principal — Gemini Flash):**
   * Llamar a la API REST de Gemini (`gemini-2.0-flash` o `gemini-1.5-flash`) enviando la imagen en Base64 y un prompt estricto solicitando respuesta **exclusivamente en JSON**.
3. **Intento #2 (Fallback — Groq Vision):**
   * Si Gemini devuelve error HTTP `429` (cuota agotada), `5xx` o timeout, capturar el error automáticamente y enviar la misma imagen a la API de Groq (`https://api.groq.com/openai/v1/chat/completions`) usando un modelo multimodal de visión (ej. `llama-3.2-11b-vision-preview` o `meta-llama/llama-4-scout-17b-16e-instruct`).
4. **Esquema JSON Estricto esperado de ambos proveedores:**

```json
{
  "name": "Nombre descriptivo del plato en español",
  "calories": 450,
  "protein_g": 32,
  "carbs_g": 45,
  "fat_g": 15
}
```

5. Permitir al usuario revisar y editar los valores estimados antes de confirmar y guardar el `FoodEntry` en SQLite. También ofrecer un formulario de **ingreso manual rápido** como alternativa sin foto.

---

## 6. Requerimientos Funcionales y Diseño de Pantallas

Implementa los siguientes 7 requerimientos funcionales con precisión:

1. **RF1 — Registro y proyección del periodo del plan (Inicio y Fin):**
   * Al abrir la app por primera vez (si no existe perfil en SQLite), mostrar `OnboardingScreen`.
   * Establecer `start_date` en la fecha actual y permitir al usuario elegir su `target_date` (o proyectarla automáticamente a un ritmo saludable de `0.5 kg/semana` por defecto).
2. **RF2 — Recolección de datos biométricos y de perfil:**
   * En `OnboardingScreen`, capturar de forma directa: sexo, edad, altura (cm), peso actual (kg), peso objetivo (kg), nivel de actividad física y meta principal (`bajar`, `mantener`, `subir`).
3. **RF3 — Cálculo automático de calorías y macronutrientes:**
   * Al guardar el onboarding, calcular inmediatamente las metas diarias con `NutritionCalculator` y redirigir a `HomeScreen`.
4. **RF4 — Barra de navegación semanal (Lunes a Domingo):**
   * En la parte superior de `HomeScreen`, mostrar `WeekSelectorBar` con los 7 días de la semana actual (Lun a Dom en español).
   * Distinguir visualmente el **día actual** (ej. punto indicador o borde) del **día seleccionado** (fondo sólido).
   * Al tocar cualquier día, actualizar `selectedDateProvider` y filtrar automáticamente las comidas y los totales de ese día.
5. **RF5 — Panel principal de progreso diario (Macros y Calorías RESTANTES):**
   * Mostrar `RemainingMacrosCard` destacando claramente **cuánto falta** por consumir en el día seleccionado:
     * Calorías restantes (indicador circular grande).
     * Proteínas restantes (g), Carbohidratos restantes (g) y Grasas restantes (g) con barras de progreso individuales.
   * Si el usuario excede la meta en algún indicador (`restante < 0`), cambiar el color a rojo/ámbar y mostrar `+X excedidas` en lugar de números negativos.
   * Debajo, listar las comidas registradas ese día (`FoodEntryTile`) con opción de eliminar, más un botón flotante (`+`) para escanear con IA o agregar manualmente.
6. **RF6 — Barra e historial de progreso general:**
   * En la parte inferior de `HomeScreen`, incluir `OverallProgressBar` mostrando la evolución acumulada desde `start_date` hasta `target_date`:
     * Progreso temporal (`Día X de Y` y porcentaje en barra horizontal).
     * Progreso de peso (`initial_weight_kg` $\rightarrow$ `current_weight_kg` $\rightarrow$ `target_weight_kg`).
7. **RF7 — Gestión de perfil y actualización reactiva de metas:**
   * Acceso desde el ícono de perfil en el `AppBar` hacia `ProfileScreen`.
   * Permitir editar peso actual, peso objetivo, actividad, meta y fecha fin.
   * Al guardar, actualizar SQLite (y registrar en `weight_logs` si cambió el peso) y refrescar `profileProvider`. Toda la app (calorías, macros, proyección y barras de progreso) debe recalcularse y actualizarse automáticamente sin reiniciar.

---

## 7. Orden de Ejecución para Antigravity

Ejecuta la creación del proyecto en este orden:

1. Configura `pubspec.yaml`, `.env` (con placeholders) y `.gitignore`.
2. Crea los modelos en `lib/models/` y el motor `NutritionCalculator` en `lib/services/`.
3. Crea `DatabaseHelper` y los repositorios SQLite en `lib/data/`.
4. Implementa los providers reactivos de Riverpod en `lib/providers/`.
5. Implementa `AiFoodService` con el flujo `Gemini Flash -> Groq Fallback`.
6. Construye las pantallas (`OnboardingScreen`, `HomeScreen`, `ScanFoodScreen`, `ProfileScreen`) y widgets reutilizables (`WeekSelectorBar`, `RemainingMacrosCard`, `OverallProgressBar`).
7. Verifica que el proyecto compile sin errores de análisis estático (`flutter analyze`) y que el flujo completo (Onboarding $\rightarrow$ Home $\rightarrow$ Agregar Comida $\rightarrow$ Editar Perfil con recálculo reactivo) funcione correctamente.