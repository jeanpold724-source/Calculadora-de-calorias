import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Ingrediente individual detectado en la fotografía por la IA.
class AiScannedIngredient {
  const AiScannedIngredient({
    required this.name,
    required this.portion,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String name;
  final String portion;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

/// Resultado estructurado del análisis nutricional de una imagen.
class AiFoodAnalysisResult {
  const AiFoodAnalysisResult({
    required this.name,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.providerUsed,
    required this.usedFallback,
    this.ingredients = const [],
  });

  final String name;
  final double calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String providerUsed;
  final bool usedFallback;
  final List<AiScannedIngredient> ingredients;
}

class AiFoodException implements Exception {
  const AiFoodException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _ProviderHttpFailure implements Exception {
  const _ProviderHttpFailure(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get shouldFallback => statusCode == 429 || statusCode >= 500;
}

/// Servicio de análisis de comidas con flujo Gemini Flash -> Groq Vision Fallback.
class AiFoodService {
  AiFoodService({
    http.Client? httpClient,
    String? geminiApiKey,
    String? groqApiKey,
    Duration timeout = const Duration(seconds: 25),
  }) : _httpClient = httpClient ?? http.Client(),
       _geminiApiKeyOverride = geminiApiKey,
       _groqApiKeyOverride = groqApiKey,
       _timeout = timeout;

  static const List<String> _geminiModels = [
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
  ];
  static const String _groqEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _groqVisionModel = 'qwen/qwen3.8-27b';

  static const String _analysisPrompt = '''
Analiza la imagen de esta comida y estima su información nutricional para una porción realista mostrada en la foto, desglosando cada ingrediente visible (carnes, verduras, arroz, huevos, salsas, etc.) con su porción aproximada.
Responde EXCLUSIVAMENTE con un objeto JSON válido (sin texto adicional ni markdown) con exactamente estas claves:
{
  "name": "Nombre descriptivo del plato en español",
  "calories": 580,
  "protein_g": 42,
  "carbs_g": 55,
  "fat_g": 18,
  "ingredients": [
    {
      "name": "Pechuga de pollo a la plancha",
      "portion": "150 g",
      "calories": 248,
      "protein_g": 46,
      "carbs_g": 0,
      "fat_g": 5
    },
    {
      "name": "Arroz blanco cocido",
      "portion": "1 taza (160 g)",
      "calories": 208,
      "protein_g": 4,
      "carbs_g": 45,
      "fat_g": 0
    }
  ]
}
Usa números positivos en calorías y gramos, y asegúrate de que la suma de los ingredientes sea coherente con los totales del plato.
''';

  final http.Client _httpClient;
  final String? _geminiApiKeyOverride;
  final String? _groqApiKeyOverride;
  final Duration _timeout;

  String? get _geminiKey {
    final override = _geminiApiKeyOverride;
    if (override != null) return override.trim();
    return dotenv.isInitialized ? dotenv.env['GEMINI_API_KEY']?.trim() : null;
  }

  String? get _groqKey {
    final override = _groqApiKeyOverride;
    if (override != null) return override.trim();
    return dotenv.isInitialized ? dotenv.env['GROQ_API_KEY']?.trim() : null;
  }

  static bool _isConfiguredKey(String? key, String placeholder) {
    if (key == null || key.isEmpty) return false;
    return key != placeholder;
  }

  /// Analiza una imagen de comida en bytes usando Gemini Flash con fallback a Groq Vision.
  Future<AiFoodAnalysisResult> analyzeFoodImage(
    Uint8List imageBytes, {
    String mimeType = 'image/jpeg',
  }) async {
    if (imageBytes.isEmpty) {
      throw const AiFoodException('La imagen seleccionada está vacía.');
    }

    final geminiKey = _geminiKey;
    final groqKey = _groqKey;
    final hasGemini = _isConfiguredKey(geminiKey, 'TU_API_KEY_DE_GEMINI');
    final hasGroq = _isConfiguredKey(groqKey, 'TU_API_KEY_DE_GROQ');

    if (!hasGemini && !hasGroq) {
      throw const AiFoodException(
        'Configura GEMINI_API_KEY o GROQ_API_KEY en el archivo .env para usar el escáner con IA, o utiliza el ingreso manual.',
      );
    }

    final base64Image = base64Encode(imageBytes);
    String? geminiErrorMessage;

    if (hasGemini) {
      try {
        final rawJson = await _analyzeWithGemini(
          apiKey: geminiKey!,
          base64Image: base64Image,
          mimeType: mimeType,
        );
        return _parseFoodJson(
          rawJson,
          providerUsed: 'Gemini Flash',
          usedFallback: false,
        );
      } on TimeoutException {
        geminiErrorMessage = 'Tiempo de espera agotado con Gemini.';
      } on _ProviderHttpFailure catch (e) {
        geminiErrorMessage = e.message;
        if (!e.shouldFallback && !hasGroq) {
          throw AiFoodException(e.message);
        }
      } catch (e) {
        geminiErrorMessage = 'Error con Gemini: $e';
      }
    }

    if (hasGroq) {
      try {
        final rawJson = await _analyzeWithGroq(
          apiKey: groqKey!,
          base64Image: base64Image,
          mimeType: mimeType,
        );
        return _parseFoodJson(
          rawJson,
          providerUsed: 'Groq Vision',
          usedFallback: hasGemini,
        );
      } on TimeoutException {
        throw const AiFoodException(
          'Tiempo de espera agotado al analizar la imagen con Groq Vision.',
        );
      } on _ProviderHttpFailure catch (e) {
        final prefix = geminiErrorMessage != null
            ? '$geminiErrorMessage | Fallback Groq: '
            : '';
        throw AiFoodException('$prefix${e.message}');
      } catch (e) {
        final prefix = geminiErrorMessage != null
            ? '$geminiErrorMessage | Fallback Groq: '
            : '';
        throw AiFoodException('${prefix}No se pudo analizar la imagen: $e');
      }
    }

    throw AiFoodException(
      geminiErrorMessage ?? 'No se pudo completar el análisis con IA.',
    );
  }

  Future<String> _analyzeWithGemini({
    required String apiKey,
    required String base64Image,
    required String mimeType,
  }) async {
    for (var i = 0; i < _geminiModels.length; i++) {
      final model = _geminiModels[i];
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
      );
      final body = jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': _analysisPrompt},
              {
                'inlineData': {
                  'mimeType': mimeType,
                  'data': base64Image,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
        },
      });

      final response = await _httpClient
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        final hasNextGemini = i + 1 < _geminiModels.length;
        final retryableOnAlternateModel =
            response.statusCode == 404 || response.statusCode == 503;
        if (hasNextGemini && retryableOnAlternateModel) {
          continue;
        }
        throw _ProviderHttpFailure(
          response.statusCode,
          'Gemini ($model) respondió con HTTP ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const AiFoodException(
          'Gemini no devolvió candidatos de respuesta.',
        );
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) {
        throw const AiFoodException('Gemini devolvió una respuesta vacía.');
      }

      String? text;
      for (final part in parts.whereType<Map<String, dynamic>>()) {
        if (part['thought'] == true) continue;
        final candidateText = part['text'] as String?;
        if (candidateText != null && candidateText.trim().isNotEmpty) {
          text = candidateText;
          break;
        }
      }
      text ??= parts
          .whereType<Map<String, dynamic>>()
          .map((p) => p['text'] as String?)
          .lastWhere(
            (t) => t != null && t.trim().isNotEmpty,
            orElse: () => null,
          );

      if (text == null || text.trim().isEmpty) {
        throw const AiFoodException('Gemini no generó texto JSON válido.');
      }
      return text;
    }

    throw const AiFoodException('Ningún modelo de Gemini respondió.');
  }

  Future<String> _analyzeWithGroq({
    required String apiKey,
    required String base64Image,
    required String mimeType,
  }) async {
    final uri = Uri.parse(_groqEndpoint);
    final body = jsonEncode({
      'model': _groqVisionModel,
      'temperature': 0.2,
      'response_format': {'type': 'json_object'},
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': _analysisPrompt},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:$mimeType;base64,$base64Image'},
            },
          ],
        },
      ],
    });

    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: body,
        )
        .timeout(_timeout);

    if (response.statusCode != 200) {
      throw _ProviderHttpFailure(
        response.statusCode,
        'Groq respondió con HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw const AiFoodException('Groq no devolvió opciones de respuesta.');
    }

    final message = choices.first['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw const AiFoodException('Groq devolvió contenido vacío.');
    }
    return content;
  }

  AiFoodAnalysisResult _parseFoodJson(
    String rawText, {
    required String providerUsed,
    required bool usedFallback,
  }) {
    final cleaned = _extractJsonObject(rawText);
    final dynamic parsed = jsonDecode(cleaned);
    if (parsed is! Map<String, dynamic>) {
      throw const AiFoodException('La IA no devolvió un objeto JSON válido.');
    }

    final rawName = parsed['name']?.toString().trim();
    final name = (rawName == null || rawName.isEmpty)
        ? 'Comida escaneada'
        : rawName;

    final rawIngredients = parsed['ingredients'];
    final ingredients = <AiScannedIngredient>[];
    if (rawIngredients is List) {
      for (final item in rawIngredients) {
        if (item is! Map) continue;
        final itemName = item['name']?.toString().trim();
        if (itemName == null || itemName.isEmpty) continue;
        final rawPortion = item['portion']?.toString().trim();
        final portion = (rawPortion == null || rawPortion.isEmpty)
            ? '1 porción'
            : rawPortion;
        ingredients.add(
          AiScannedIngredient(
            name: itemName,
            portion: portion,
            calories: _parsePositiveDouble(item['calories']),
            proteinG: _parsePositiveDouble(item['protein_g']),
            carbsG: _parsePositiveDouble(item['carbs_g']),
            fatG: _parsePositiveDouble(item['fat_g']),
          ),
        );
      }
    }

    var calories = _parsePositiveDouble(parsed['calories']);
    var proteinG = _parsePositiveDouble(parsed['protein_g']);
    var carbsG = _parsePositiveDouble(parsed['carbs_g']);
    var fatG = _parsePositiveDouble(parsed['fat_g']);

    if (calories <= 0 && ingredients.isNotEmpty) {
      calories = ingredients.fold(0.0, (sum, i) => sum + i.calories);
      proteinG = ingredients.fold(0.0, (sum, i) => sum + i.proteinG);
      carbsG = ingredients.fold(0.0, (sum, i) => sum + i.carbsG);
      fatG = ingredients.fold(0.0, (sum, i) => sum + i.fatG);
    }

    return AiFoodAnalysisResult(
      name: name,
      calories: calories,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      providerUsed: providerUsed,
      usedFallback: usedFallback,
      ingredients: ingredients,
    );
  }

  String _extractJsonObject(String rawText) {
    var trimmed = rawText.trim();
    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start != -1 && end > start) {
      return trimmed.substring(start, end + 1);
    }
    return trimmed;
  }

  double _parsePositiveDouble(dynamic value) {
    if (value is num) {
      return math.max(0.0, value.toDouble());
    }
    if (value is String) {
      final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(value);
      if (match != null) {
        final normalized = match.group(0)!.replaceAll(',', '.');
        return math.max(0.0, double.tryParse(normalized) ?? 0.0);
      }
    }
    return 0.0;
  }
}
