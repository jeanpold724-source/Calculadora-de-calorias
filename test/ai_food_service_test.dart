import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:caloria_tracker/services/ai_food_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final sampleImage = Uint8List.fromList([1, 2, 3, 4]);

  group('AiFoodService', () {
    test('usa Gemini Flash como proveedor principal cuando responde 200', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'name': 'Bowl de salmón y quinoa',
                        'calories': 520,
                        'protein_g': 38,
                        'carbs_g': 46,
                        'fat_g': 18,
                        'ingredients': [
                          {
                            'name': 'Salmón a la plancha',
                            'portion': '150 g',
                            'calories': 290,
                            'protein_g': 31,
                            'carbs_g': 0,
                            'fat_g': 16,
                          },
                          {
                            'name': 'Quinoa cocida',
                            'portion': '1 taza (185 g)',
                            'calories': 230,
                            'protein_g': 7,
                            'carbs_g': 46,
                            'fat_g': 2,
                          },
                        ],
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = AiFoodService(
        httpClient: mockClient,
        geminiApiKey: 'test-gemini-key',
        groqApiKey: 'test-groq-key',
      );

      final result = await service.analyzeFoodImage(sampleImage);
      expect(result.name, 'Bowl de salmón y quinoa');
      expect(result.calories, 520);
      expect(result.proteinG, 38);
      expect(result.carbsG, 46);
      expect(result.fatG, 18);
      expect(result.providerUsed, 'Gemini Flash');
      expect(result.usedFallback, isFalse);
      expect(result.ingredients.length, 2);
      expect(result.ingredients.first.name, 'Salmón a la plancha');
      expect(result.ingredients.first.portion, '150 g');
      expect(result.ingredients.last.name, 'Quinoa cocida');
    });

    test('hace fallback automático a Groq Vision si Gemini devuelve HTTP 429', () async {
      var calls = 0;
      final mockClient = MockClient((request) async {
        calls++;
        if (request.url.host == 'generativelanguage.googleapis.com') {
          return http.Response('Rate limit exceeded', 429);
        }
        expect(request.url.host, 'api.groq.com');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '''```json
                  {
                    "name": "Pechuga a la plancha con ensalada",
                    "calories": 410,
                    "protein_g": 42,
                    "carbs_g": 18,
                    "fat_g": 14
                  }
                  ```''',
                },
              },
            ],
          }),
          200,
        );
      });

      final service = AiFoodService(
        httpClient: mockClient,
        geminiApiKey: 'test-gemini-key',
        groqApiKey: 'test-groq-key',
      );

      final result = await service.analyzeFoodImage(sampleImage);
      expect(calls, 2);
      expect(result.name, 'Pechuga a la plancha con ensalada');
      expect(result.calories, 410);
      expect(result.proteinG, 42);
      expect(result.carbsG, 18);
      expect(result.fatG, 14);
      expect(result.providerUsed, 'Groq Vision');
      expect(result.usedFallback, isTrue);
    });

    test('hace fallback a Groq Vision si Gemini lanza TimeoutException', () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'generativelanguage.googleapis.com') {
          throw TimeoutException('Timed out');
        }
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'name': 'Tostadas con huevo y aguacate',
                    'calories': 390,
                    'protein_g': 19,
                    'carbs_g': 31,
                    'fat_g': 21,
                  }),
                },
              },
            ],
          }),
          200,
        );
      });

      final service = AiFoodService(
        httpClient: mockClient,
        geminiApiKey: 'test-gemini-key',
        groqApiKey: 'test-groq-key',
      );

      final result = await service.analyzeFoodImage(sampleImage);
      expect(result.providerUsed, 'Groq Vision');
      expect(result.usedFallback, isTrue);
      expect(result.name, 'Tostadas con huevo y aguacate');
    });

    test('ignora partes thought de Gemini y usa modelo alternativo ante 404', () async {
      var geminiCalls = 0;
      final mockClient = MockClient((request) async {
        geminiCalls++;
        if (geminiCalls == 1) {
          return http.Response('Model not found', 404);
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Analizando imagen...', 'thought': true},
                    {
                      'text': jsonEncode({
                        'name': 'Ensalada César con pollo',
                        'calories': 430,
                        'protein_g': 34,
                        'carbs_g': 16,
                        'fat_g': 24,
                      }),
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = AiFoodService(
        httpClient: mockClient,
        geminiApiKey: 'test-gemini-key',
        groqApiKey: 'test-groq-key',
      );

      final result = await service.analyzeFoodImage(sampleImage);
      expect(geminiCalls, 2);
      expect(result.providerUsed, 'Gemini Flash');
      expect(result.usedFallback, isFalse);
      expect(result.name, 'Ensalada César con pollo');
      expect(result.calories, 430);
    });

    test('lanza AiFoodException clara si no hay claves configuradas', () async {
      final service = AiFoodService(
        httpClient: MockClient((_) async => http.Response('', 500)),
        geminiApiKey: 'TU_API_KEY_DE_GEMINI',
        groqApiKey: 'TU_API_KEY_DE_GROQ',
      );

      expect(
        () => service.analyzeFoodImage(sampleImage),
        throwsA(isA<AiFoodException>()),
      );
    });
  });
}
