import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../exceptions/exceptions.dart';
import '../models/category.dart';
import '../models/model_parsers.dart';
import '../models/recipe.dart';
import '../models/recipe_page.dart';
import '../repositories/data_sources.dart';

/// REST client for api-resep-masakan.
///
/// This service only handles HTTP and API-to-model conversion. Caching,
/// Firestore, and Provider state belong to higher layers.
class RecipeApiService implements RecipeRemoteDataSource {
  RecipeApiService({http.Client? client, Duration? timeout})
    : _client = client ?? http.Client(),
      _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final Duration _timeout;

  @override
  Future<List<Category>> fetchCategories() async {
    final body = await _getJson(_buildUri(ApiConfig.categoriesPath));
    final data = _requireMapList(body['data'], 'categories');
    return data.map(Category.fromMap).toList(growable: false);
  }

  /// Compatibility adapter for the initial ExploreScreen.
  ///
  /// New code should use [fetchCategories] so category slugs and counts are
  /// not discarded.
  Future<List<String>> fetchCategoryNames() async {
    final categories = await fetchCategories();
    return categories.map((category) => category.name).toList(growable: false);
  }

  @override
  Future<RecipePage<Recipe>> fetchRecipesPage({
    int page = 1,
    int limit = ApiConfig.pageSize,
  }) async {
    if (page < 1) {
      throw ArgumentError.value(page, 'page', 'Harus lebih besar dari 0.');
    }
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'Harus lebih besar dari 0.');
    }

    final body = await _getJson(
      _buildUri(ApiConfig.recipesPath, <String, String>{
        'scope': ApiConfig.scope,
        'limit': limit.toString(),
        'page': page.toString(),
      }),
    );
    final data = _requireMapList(body['data'], 'recipes');
    final recipes = data
        .map(
          (item) => Recipe.fromMap(<String, dynamic>{
            ...item,
            'source': RecipeSource.api.name,
            'sourceName': ApiConfig.sourceName,
            'sourceUrl': ApiConfig.sourceUrl,
          }, defaultSource: RecipeSource.api),
        )
        .toList(growable: false);

    return RecipePage<Recipe>.fromApiResponse(
      items: recipes,
      response: body,
      requestedPage: page,
      requestedLimit: limit,
    );
  }

  /// Fetches all API recipes by following the API pagination metadata.
  @override
  Future<List<Recipe>> fetchAllRecipes() async {
    final recipes = <Recipe>[];
    var page = 1;
    const maxPages = 1000;

    while (true) {
      if (page > maxPages) {
        throw const InvalidResponseException(
          'Pagination API tidak berhenti setelah batas aman.',
        );
      }

      final result = await fetchRecipesPage(
        page: page,
        limit: ApiConfig.pageSize,
      );
      recipes.addAll(result.items);

      if (!result.hasNextPage) break;
      if (result.currentPage < page) {
        throw const InvalidResponseException(
          'Metadata halaman API tidak valid.',
        );
      }
      page = result.currentPage + 1;
    }

    return List<Recipe>.unmodifiable(recipes);
  }

  @override
  Future<Recipe> fetchRecipeDetail(String slug) async {
    final normalizedSlug = slug.trim();
    if (normalizedSlug.isEmpty) {
      throw ArgumentError.value(slug, 'slug', 'Slug tidak boleh kosong.');
    }

    final body = await _getJson(
      _buildUri(
        '${ApiConfig.recipesPath}/${Uri.encodeComponent(normalizedSlug)}',
      ),
    );
    final data = _requireMap(body['data'], 'recipe detail');

    return Recipe.fromMap(<String, dynamic>{
      ...data,
      'source': RecipeSource.api.name,
      'sourceName': ApiConfig.sourceName,
      'sourceUrl': ApiConfig.sourceUrl,
    }, defaultSource: RecipeSource.api);
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    return Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(_timeout);
      Map<String, dynamic>? body;

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          body = Map<String, dynamic>.from(decoded);
        }
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw const InvalidResponseException(
            'Respons API bukan JSON yang valid.',
          );
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = stringOrNull(body?['message']);
        if (response.statusCode == 404) {
          throw NotFoundException(message ?? 'Data resep tidak ditemukan.');
        }
        throw ApiException(
          message ?? 'Server mengembalikan status ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }

      if (body == null) {
        throw const InvalidResponseException();
      }
      if (body['success'] == false) {
        throw ApiException(
          stringOrNull(body['message']) ?? 'API gagal memproses permintaan.',
        );
      }
      return body;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiTimeoutException();
    } on SocketException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on FormatException {
      throw const InvalidResponseException(
        'Respons API bukan JSON yang valid.',
      );
    }
  }

  List<Map<String, dynamic>> _requireMapList(Object? value, String fieldName) {
    if (value is! List) {
      throw InvalidResponseException(
        'Field "$fieldName" pada respons API bukan daftar.',
      );
    }

    return value
        .map((item) {
          if (item is! Map) {
            throw InvalidResponseException(
              'Item pada field "$fieldName" bukan object.',
            );
          }
          return Map<String, dynamic>.from(item);
        })
        .toList(growable: false);
  }

  Map<String, dynamic> _requireMap(Object? value, String fieldName) {
    if (value is! Map) {
      throw InvalidResponseException(
        'Field "$fieldName" pada respons API bukan object.',
      );
    }
    return Map<String, dynamic>.from(value);
  }
}
