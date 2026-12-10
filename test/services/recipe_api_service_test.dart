import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resep_nusantara/config/api_config.dart';
import 'package:resep_nusantara/exceptions/exceptions.dart';
import 'package:resep_nusantara/models/models.dart';
import 'package:resep_nusantara/services/recipe_api_service.dart';

void main() {
  group('RecipeApiService', () {
    test('fetchCategories parses category count from API response', () async {
      final service = RecipeApiService(
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/categories');
          return _response(<String, dynamic>{
            'success': true,
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'Sup & Soto',
                'slug': 'sup-soto',
                '_count': <String, dynamic>{'recipes': 21},
              },
            ],
          });
        }),
      );

      final categories = await service.fetchCategories();

      expect(categories.single.name, 'Sup & Soto');
      expect(categories.single.slug, 'sup-soto');
      expect(categories.single.recipeCount, 21);
    });

    test('fetchRecipesPage maps API UUID to slug as Recipe.id', () async {
      final service = RecipeApiService(
        client: MockClient((request) async {
          expect(request.url.queryParameters['scope'], ApiConfig.scope);
          expect(request.url.queryParameters['limit'], '100');
          expect(request.url.queryParameters['page'], '1');
          return _response(<String, dynamic>{
            'success': true,
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'api-uuid',
                'slug': 'rendang-daging-khas-minang',
                'name': 'Rendang Daging Khas Minang',
                'difficulty': 'HARD',
                'spicinessLevel': 2,
                'nutrition': <String, dynamic>{'protein': '22'},
              },
            ],
            'meta': <String, dynamic>{
              'page': 1,
              'totalItems': 190,
              'totalPages': 2,
              'hasNextPage': true,
              'hasPrevPage': false,
            },
          });
        }),
      );

      final result = await service.fetchRecipesPage();

      expect(result.items.single.id, 'rendang-daging-khas-minang');
      expect(result.items.single.source, RecipeSource.api);
      expect(result.items.single.difficulty, RecipeDifficulty.hard);
      expect(result.items.single.nutrition?.protein, 22);
      expect(result.hasNextPage, isTrue);
      expect(result.totalItems, 190);
    });

    test('fetchAllRecipes follows pagination until the last page', () async {
      var requestCount = 0;
      final service = RecipeApiService(
        client: MockClient((request) async {
          requestCount++;
          final page = request.url.queryParameters['page'];
          if (page == '1') {
            return _response(<String, dynamic>{
              'success': true,
              'data': List<Map<String, dynamic>>.generate(
                100,
                (index) => <String, dynamic>{
                  'slug': 'recipe-$index',
                  'name': 'Recipe $index',
                },
              ),
              'meta': <String, dynamic>{
                'page': 1,
                'totalItems': 190,
                'totalPages': 2,
                'hasNextPage': true,
              },
            });
          }
          return _response(<String, dynamic>{
            'success': true,
            'data': List<Map<String, dynamic>>.generate(
              90,
              (index) => <String, dynamic>{
                'slug': 'recipe-${index + 100}',
                'name': 'Recipe ${index + 100}',
              },
            ),
            'meta': <String, dynamic>{
              'page': 2,
              'totalItems': 190,
              'totalPages': 2,
              'hasNextPage': false,
            },
          });
        }),
      );

      final recipes = await service.fetchAllRecipes();

      expect(requestCount, 2);
      expect(recipes, hasLength(190));
      expect(recipes.last.id, 'recipe-189');
    });

    test('fetchRecipeDetail parses ingredient groups and steps', () async {
      final service = RecipeApiService(
        client: MockClient((request) async {
          expect(
            request.url.path,
            '/api/v1/recipes/rendang-daging-khas-minang',
          );
          return _response(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'id': 'api-uuid',
              'slug': 'rendang-daging-khas-minang',
              'name': 'Rendang Daging Khas Minang',
              'ingredientGroups': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'Bahan Utama',
                  'orderIndex': 1,
                  'ingredients': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'name': 'Daging Sapi',
                      'amount': '1',
                      'unit': 'kg',
                    },
                  ],
                },
              ],
              'steps': <Map<String, dynamic>>[
                <String, dynamic>{
                  'stepNumber': 1,
                  'title': 'Rebus',
                  'instruction': 'Rebus sampai matang.',
                },
              ],
            },
          });
        }),
      );

      final recipe = await service.fetchRecipeDetail(
        'rendang-daging-khas-minang',
      );

      expect(recipe.id, 'rendang-daging-khas-minang');
      expect(recipe.ingredientGroups.single.name, 'Bahan Utama');
      expect(recipe.ingredientGroups.single.ingredients.single.amount, 1);
      expect(recipe.steps.single.instruction, 'Rebus sampai matang.');
    });

    test('maps HTTP 404 to NotFoundException', () async {
      final service = RecipeApiService(
        client: MockClient((_) async {
          return _response(<String, dynamic>{
            'success': false,
            'message': 'Resep tidak ditemukan',
          }, statusCode: 404);
        }),
      );

      expect(
        () => service.fetchRecipeDetail('missing'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('maps invalid JSON to InvalidResponseException', () async {
      final service = RecipeApiService(
        client: MockClient((_) async => http.Response('not-json', 200)),
      );

      expect(
        () => service.fetchCategories(),
        throwsA(isA<InvalidResponseException>()),
      );
    });

    test('maps network and timeout failures', () async {
      final networkService = RecipeApiService(
        client: MockClient((_) async {
          throw const SocketException('offline');
        }),
      );
      expect(
        () => networkService.fetchCategories(),
        throwsA(isA<NetworkException>()),
      );

      final timeoutService = RecipeApiService(
        timeout: const Duration(milliseconds: 1),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _response(<String, dynamic>{
            'success': true,
            'data': <dynamic>[],
          });
        }),
      );
      expect(
        () => timeoutService.fetchCategories(),
        throwsA(isA<ApiTimeoutException>()),
      );
    });
  });
}

http.Response _response(Map<String, dynamic> body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: <String, String>{'content-type': 'application/json'},
  );
}
