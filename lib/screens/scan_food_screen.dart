import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../core/constants/nutrition_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/food_log_provider.dart';
import '../providers/repository_providers.dart';
import '../providers/selected_date_provider.dart';

/// Pantalla para escanear platos con IA (Gemini -> Groq fallback), ver ingredientes por porción o ingreso manual.
class ScanFoodScreen extends ConsumerStatefulWidget {
  const ScanFoodScreen({super.key});

  @override
  ConsumerState<ScanFoodScreen> createState() => _ScanFoodScreenState();
}

class _ScanFoodScreenState extends ConsumerState<ScanFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _nameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  bool _isAiMode = true;
  bool _isAnalyzing = false;
  bool _isSaving = false;
  Uint8List? _selectedImageBytes;
  String? _providerLabel;
  bool _usedFallback = false;
  String? _aiErrorMessage;
  FoodSource _entrySource = FoodSource.manual;
  List<FoodIngredientDraft> _ingredients = [];

  @override
  void dispose() {
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  double? _parseDouble(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  String _inferMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    setState(() {
      _aiErrorMessage = null;
      _providerLabel = null;
      _usedFallback = false;
    });

    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 80,
      );
    } on PlatformException catch (e) {
      setState(() {
        _aiErrorMessage =
            'No se pudo acceder a la ${source == ImageSource.camera ? 'cámara' : 'galería'}: ${e.message ?? e.code}';
      });
      return;
    } on UnimplementedError {
      setState(() {
        _aiErrorMessage =
            'La cámara no está disponible en este dispositivo. Prueba con "Galería" o "Ingreso manual".';
      });
      return;
    } catch (e) {
      setState(() {
        _aiErrorMessage = 'Error al seleccionar la imagen: $e';
      });
      return;
    }

    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final mimeType = _inferMimeType(picked.path);

    setState(() {
      _selectedImageBytes = bytes;
      _isAnalyzing = true;
    });

    try {
      final result = await ref
          .read(aiFoodServiceProvider)
          .analyzeFoodImage(bytes, mimeType: mimeType);

      if (!mounted) return;
      setState(() {
        _nameController.text = result.name;
        _caloriesController.text = result.calories.round().toString();
        _proteinController.text = result.proteinG.round().toString();
        _carbsController.text = result.carbsG.round().toString();
        _fatController.text = result.fatG.round().toString();
        _providerLabel = result.providerUsed;
        _usedFallback = result.usedFallback;
        _entrySource = FoodSource.aiPhoto;
        _ingredients = result.ingredients
            .map(
              (item) => FoodIngredientDraft(
                name: item.name,
                portion: item.portion,
                calories: item.calories,
                proteinG: item.proteinG,
                carbsG: item.carbsG,
                fatG: item.fatG,
              ),
            )
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _aiErrorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  void _syncTotalsFromIngredients() {
    if (_ingredients.isEmpty) return;
    final totalCal = _ingredients.fold(0.0, (s, i) => s + i.calories);
    final totalP = _ingredients.fold(0.0, (s, i) => s + i.proteinG);
    final totalC = _ingredients.fold(0.0, (s, i) => s + i.carbsG);
    final totalF = _ingredients.fold(0.0, (s, i) => s + i.fatG);
    _caloriesController.text = totalCal.round().toString();
    _proteinController.text = totalP.round().toString();
    _carbsController.text = totalC.round().toString();
    _fatController.text = totalF.round().toString();
  }

  void _calculateCaloriesFromMacros() {
    final p = _parseDouble(_proteinController.text) ?? 0;
    final c = _parseDouble(_carbsController.text) ?? 0;
    final f = _parseDouble(_fatController.text) ?? 0;
    final kcal = (p * 4) + (c * 4) + (f * 9);
    setState(() {
      _caloriesController.text = kcal.round().toString();
    });
  }

  Future<void> _openIngredientEditor({int? index}) async {
    final existing = index != null ? _ingredients[index] : null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final portionCtrl = TextEditingController(
      text: existing?.portion ?? '100 g',
    );
    final calCtrl = TextEditingController(
      text: existing != null ? existing.calories.round().toString() : '',
    );
    final pCtrl = TextEditingController(
      text: existing != null ? existing.proteinG.round().toString() : '0',
    );
    final cCtrl = TextEditingController(
      text: existing != null ? existing.carbsG.round().toString() : '0',
    );
    final fCtrl = TextEditingController(
      text: existing != null ? existing.fatG.round().toString() : '0',
    );
    final modalFormKey = GlobalKey<FormState>();

    final saved = await showModalBottomSheet<FoodIngredientDraft>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: modalFormKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.colors.borderSubtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    existing == null
                        ? 'Agregar ingrediente'
                        : 'Editar ingrediente',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: context.colors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Ingrediente',
                      hintText: 'Ej. Arroz blanco cocido',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Ingresa el nombre'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: portionCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Porción',
                            hintText: '150 g / 1 taza',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresa porción'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: calCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Calorías',
                            suffixText: 'kcal',
                          ),
                          validator: (v) {
                            final n = _parseDouble(v ?? '');
                            return (n == null || n < 0) ? 'Inválido' : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: pCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Prot (g)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: cCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Carb (g)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: fCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Grasa (g)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () {
                      if (!modalFormKey.currentState!.validate()) return;
                      Navigator.of(sheetCtx).pop(
                        FoodIngredientDraft(
                          name: nameCtrl.text.trim(),
                          portion: portionCtrl.text.trim(),
                          calories: _parseDouble(calCtrl.text) ?? 0,
                          proteinG: _parseDouble(pCtrl.text) ?? 0,
                          carbsG: _parseDouble(cCtrl.text) ?? 0,
                          fatG: _parseDouble(fCtrl.text) ?? 0,
                        ),
                      );
                    },
                    child: const Text('Guardar ingrediente'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (saved != null) {
      setState(() {
        if (index != null) {
          _ingredients[index] = saved;
        } else {
          _ingredients = [..._ingredients, saved];
        }
        _syncTotalsFromIngredients();
      });
    }
  }

  Future<void> _saveFood() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(foodLogProvider.notifier).addFoodEntry(
            name: _nameController.text.trim(),
            calories: _parseDouble(_caloriesController.text)!,
            proteinG: _parseDouble(_proteinController.text) ?? 0,
            carbsG: _parseDouble(_carbsController.text) ?? 0,
            fatG: _parseDouble(_fatController.text) ?? 0,
            source: _entrySource,
            ingredients: _ingredients,
          );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar la comida: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedDate = ref.watch(selectedDateProvider);
    final dateLabel = DateFormat('EEE, d MMM', 'es').format(selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Registrar comida'),
            Text(
              dateLabel[0].toUpperCase() + dateLabel.substring(1),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: colors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeTabButton(
                      label: 'Escanear con IA',
                      icon: Icons.auto_awesome_rounded,
                      selected: _isAiMode,
                      onTap: () => setState(() {
                        _isAiMode = true;
                        if (_providerLabel != null) {
                          _entrySource = FoodSource.aiPhoto;
                        }
                      }),
                    ),
                  ),
                  Expanded(
                    child: _ModeTabButton(
                      label: 'Ingreso manual',
                      icon: Icons.edit_note_rounded,
                      selected: !_isAiMode,
                      onTap: () => setState(() {
                        _isAiMode = false;
                        _entrySource = FoodSource.manual;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            if (_isAiMode) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Column(
                  children: [
                    if (_selectedImageBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Image.memory(
                              _selectedImageBytes!,
                              height: 190,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                            if (_isAnalyzing)
                              Container(
                                height: 190,
                                width: double.infinity,
                                color: Colors.black54,
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Analizando plato e ingredientes...',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.photo_camera_back_outlined,
                              size: 36,
                              color: colors.inkPrimary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Toma o sube una foto de tu comida',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: colors.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Detecta calorías, macros e ingredientes por porción',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAnalyzing
                                ? null
                                : () => _pickAndAnalyze(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_rounded, size: 18),
                            label: const Text('Cámara'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAnalyzing
                                ? null
                                : () => _pickAndAnalyze(ImageSource.gallery),
                            icon: const Icon(
                              Icons.photo_library_rounded,
                              size: 18,
                            ),
                            label: const Text('Galería'),
                          ),
                        ),
                      ],
                    ),
                    if (_providerLabel != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.successColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: colors.successColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _usedFallback
                                    ? 'Analizado con $_providerLabel (respaldo automático). Revisa ingredientes y totales.'
                                    : 'Analizado con $_providerLabel. Puedes editar cualquier ingrediente o valor.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.inkPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_aiErrorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.dangerColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _aiErrorMessage!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.dangerColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Detalle nutricional',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.inkPrimary,
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre del plato',
                hintText: 'Ej. Pechuga a la plancha con arroz',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Ingresa el nombre del plato';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _caloriesController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Calorías totales',
                hintText: '450',
                suffixText: 'kcal',
              ),
              validator: (v) {
                final val = _parseDouble(v ?? '');
                if (val == null || val < 0) {
                  return 'Ingresa calorías válidas';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _proteinController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Proteína',
                      hintText: '32',
                      suffixText: 'g',
                    ),
                    validator: _validateNonNegativeMacro,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _carbsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Carbos',
                      hintText: '45',
                      suffixText: 'g',
                    ),
                    validator: _validateNonNegativeMacro,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _fatController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Grasas',
                      hintText: '15',
                      suffixText: 'g',
                    ),
                    validator: _validateNonNegativeMacro,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _calculateCaloriesFromMacros,
                icon: const Icon(Icons.calculate_outlined, size: 17),
                label: const Text(
                  'Calcular kcal desde macros (4/4/9)',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Ingredientes',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.inkPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                if (_ingredients.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceMuted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_ingredients.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colors.inkPrimary,
                      ),
                    ),
                  ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _openIngredientEditor(),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Agregar'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_ingredients.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.borderSubtle),
                ),
                child: Text(
                  'Al escanear una foto con IA aparecerán aquí los ingredientes detectados (carnes, verduras, arroz, etc.) con sus porciones y calorías.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colors.inkSecondary,
                    height: 1.35,
                  ),
                ),
              )
            else
              ...List.generate(_ingredients.length, (index) {
                final item = _ingredients[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _IngredientTileCard(
                    ingredient: item,
                    onTap: () => _openIngredientEditor(index: index),
                    onDelete: () {
                      setState(() {
                        _ingredients.removeAt(index);
                        if (_ingredients.isNotEmpty) {
                          _syncTotalsFromIngredients();
                        }
                      });
                    },
                  ),
                );
              }),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSaving || _isAnalyzing ? null : _saveFood,
              child: _isSaving
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: colors.ctaForeground,
                      ),
                    )
                  : const Text('Guardar comida'),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateNonNegativeMacro(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final val = _parseDouble(raw);
    if (val == null || val < 0) return 'Inválido';
    return null;
  }
}

class _IngredientTileCard extends StatelessWidget {
  const _IngredientTileCard({
    required this.ingredient,
    required this.onTap,
    required this.onDelete,
  });

  final FoodIngredientDraft ingredient;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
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
              child: Icon(
                Icons.lunch_dining_outlined,
                size: 19,
                color: colors.inkPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          ingredient.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: colors.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceMuted,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          ingredient.portion,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'P ${ingredient.proteinG.round()}g · C ${ingredient.carbsG.round()}g · G ${ingredient.fatG.round()}g',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${ingredient.calories.round()} kcal',
                  style: TextStyle(
                    fontSize: 13.5,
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
                      Icons.close_rounded,
                      size: 17,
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

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? colors.inkPrimary : colors.inkSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? colors.inkPrimary : colors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
