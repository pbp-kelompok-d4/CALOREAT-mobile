import 'dart:convert';

import 'package:caloreat_mobile/services/calorie_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('CalorieApiClient', () {
    test(
      'loads profile from the DRF route with token authentication',
      () async {
        final client = CalorieApiClient(
          baseUrl: 'https://caloreat.test',
          client: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/api/v1/calories/profile/');
            expect(request.headers['authorization'], 'Token test-token');
            return http.Response(
              jsonEncode({
                'sex': 'female',
                'birth_date': '2000-01-02',
                'height_cm': '165.0',
                'weight_kg': '60.0',
                'activity_level': 'moderate',
                'goal': 'maintain',
                'complete': true,
                'age': 26,
                'bmr': 1350,
                'maintenance': 2093,
                'goal_kcal': 2093,
              }),
              200,
            );
          }),
        );

        final profile = await client.getProfile('test-token');

        expect(profile.complete, isTrue);
        expect(profile.heightCm, 165);
        expect(profile.goalKcal, 2093);
      },
    );

    test('creates an entry at the backend plural route', () async {
      final client = CalorieApiClient(
        baseUrl: 'https://caloreat.test',
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/calories/entries/');
          expect(request.headers['authorization'], 'Token test-token');
          expect(request.headers['content-type'], contains('application/json'));
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['meal'], 'breakfast');
          expect(body['date'], '2026-12-07');
          return http.Response(
            jsonEncode({
              'entry': {
                'id': 7,
                'date': '2026-12-07',
                'meal': 'breakfast',
                'name': 'Oatmeal bowl',
                'brand': '',
                'off_code': '',
                'grams': '150.0',
                'kcal_100g': '120.0',
                'kcal': 180.0,
                'protein_100g': '4.0',
                'carbs_100g': '20.0',
                'fat_100g': '3.0',
                'nutriscore': '',
              },
              'summary': {},
            }),
            201,
          );
        }),
      );

      final entry = await client.addEntry('test-token', {
        'date': '2026-12-07',
        'meal': 'breakfast',
        'name': 'Oatmeal bowl',
        'grams': 150,
        'kcal_100g': 120,
      });

      expect(entry.id, 7);
      expect(entry.kcal, 180);
    });

    test(
      'encodes food search and parses normalized Open Food Facts data',
      () async {
        final client = CalorieApiClient(
          baseUrl: 'https://caloreat.test',
          client: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/api/v1/calories/foods/search/');
            expect(request.url.queryParameters['q'], 'oat milk');
            expect(request.url.queryParameters['page'], '1');
            return http.Response(
              jsonEncode({
                'results': [
                  {
                    'name': 'Oat milk',
                    'code': '12345678',
                    'brand': 'Example',
                    'kcal_100g': 45,
                    'protein_100g': 1,
                    'carbs_100g': 6,
                    'fat_100g': 2,
                    'nutriscore': 'b',
                  },
                ],
                'page': 1,
                'page_size': 10,
              }),
              200,
            );
          }),
        );

        final foods = await client.searchFoods('test-token', 'oat milk');

        expect(foods, hasLength(1));
        expect(foods.single.name, 'Oat milk');
        expect(foods.single.kcal100g, 45);
      },
    );
  });
}
