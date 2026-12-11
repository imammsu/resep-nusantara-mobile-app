import 'dart:convert';

import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../exceptions/repository_exception.dart';
import '../models/category.dart';
import '../models/community_recipe_page.dart';
import '../models/recipe.dart';
import '../models/recipe_page.dart';
import '../models/repository_result.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import '../services/recipe_api_service.dart';
import 'data_sources.dart';

class RecipeRepository {
  RecipeRepository({
    RecipeRemoteDataSource? api,
    CommunityDataSource? firestore,
    CacheDataSource? cache,
    AssetBundle? assetBundle,
  }) : _api = api ?? RecipeApiService(),
       _firestore = firestore ?? FirestoreService(),
       _cache = cache ?? LocalDbService(),
       _assetBundle = assetBundle ?? rootBundle;

  static const String _categoriesKey = 'categories';
  static const String _apiRecipesKey = 'api_recipes';
  static const String _communityRecipesKey = 'community_recipes';

  final RecipeRemoteDataSource _api;
  final CommunityDataSource _firestore;
  final CacheDataSource _cache;
  final AssetBundle _assetBundle;

  Future<void> clearLocalCache() async {
    final cache = _cache;
    if (cache is CacheClearDataSource) {
      await (cache as CacheClearDataSource).clearAll();
      return;
    }
    throw UnsupportedError('Cache data source tidak mendukung penghapusan.');
  }

  Future<List<Category>> getCategories({bool refresh = false}) async {
    return (await getCategoriesResult(refresh: refresh)).data;
  }

  Future<RepositoryResult<List<Category>>> getCategoriesResult({
    bool refresh = false,
  }) async {
    final cached = await _readCategoriesCache();
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final categories = await _api.fetchCategories();
      await _writeCache(
        key: _categoriesKey,
        type: 'categories',
        payload: categories.map((category) => category.toJson()).toList(),
      );
      return RepositoryResult(
        data: categories,
        source: RepositoryDataSource.remote,
      );
    } catch (error) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: _warning(error),
        );
      }
      throw _repositoryError(
        'Kategori tidak tersedia dari API dan cache lokal.',
        error,
      );
    }
  }

  Future<List<Recipe>> getAllApiRecipes({bool refresh = false}) async {
    return (await getAllApiRecipesResult(refresh: refresh)).data;
  }

  Future<RepositoryResult<List<Recipe>>> getAllApiRecipesResult({
    bool refresh = false,
  }) async {
    final cached = await _readRecipesCache(_apiRecipesKey);
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final recipes = await _api.fetchAllRecipes();
      await _writeRecipesCache(_apiRecipesKey, 'api_recipes', recipes);
      return RepositoryResult(
        data: recipes,
        source: RepositoryDataSource.remote,
      );
    } catch (apiError) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: _warning(apiError),
        );
      }

      try {
        final seed = await _readSeedRecipes();
        await _writeRecipesCache(_apiRecipesKey, 'api_seed', seed);
        return RepositoryResult(
          data: seed,
          source: RepositoryDataSource.seed,
          warning: _warning(apiError),
        );
      } catch (seedError) {
        throw _repositoryError(
          'Resep API tidak tersedia dari API, cache, atau seed.',
          seedError,
          cause: apiError,
        );
      }
    }
  }

  Future<RepositoryResult<RecipePage<Recipe>>> getApiRecipesPageResult({
    int page = 1,
    int limit = ApiConfig.pageSize,
    bool refresh = false,
  }) async {
    if (page < 1 || limit < 1) {
      throw ArgumentError('Page dan limit harus lebih besar dari 0.');
    }

    final key = 'api_recipes_page:$page:$limit';
    final cached = await _readRecipePageCache(key);
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final result = await _api.fetchRecipesPage(page: page, limit: limit);
      await _writeRecipePageCache(key, 'api_recipes_page', result);
      return RepositoryResult(
        data: result,
        source: RepositoryDataSource.remote,
      );
    } catch (apiError) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: _warning(apiError),
        );
      }

      if (page == 1) {
        try {
          final seed = await _readSeedRecipes();
          final items = seed.take(limit).toList(growable: false);
          final seedPage = RecipePage<Recipe>(
            items: items,
            currentPage: 1,
            totalItems: seed.length,
            totalPages: (seed.length / limit).ceil(),
            hasNextPage: seed.length > limit,
            hasPreviousPage: false,
          );
          await _writeRecipePageCache(key, 'api_seed_page', seedPage);
          return RepositoryResult(
            data: seedPage,
            source: RepositoryDataSource.seed,
            warning: _warning(apiError),
          );
        } catch (seedError) {
          throw _repositoryError(
            'Halaman resep API tidak tersedia dari API, cache, atau seed.',
            seedError,
            cause: apiError,
          );
        }
      }

      throw _repositoryError(
        'Halaman resep API tidak tersedia dari API atau cache.',
        apiError,
      );
    }
  }

  Future<Recipe> getApiRecipeDetail(String slug, {bool refresh = false}) async {
    return (await getApiRecipeDetailResult(slug, refresh: refresh)).data;
  }

  Future<RepositoryResult<Recipe>> getApiRecipeDetailResult(
    String slug, {
    bool refresh = false,
  }) async {
    final key = 'api_recipe:$slug';
    final cached = await _readRecipeCache(key);
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final recipe = await _api.fetchRecipeDetail(slug);
      await _writeRecipeCache(key, 'api_recipe_detail', recipe);
      return RepositoryResult(
        data: recipe,
        source: RepositoryDataSource.remote,
      );
    } catch (error) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: _warning(error),
        );
      }

      final seed = await _readSeedRecipes();
      final seedRecipe = seed.where((recipe) => recipe.id == slug).firstOrNull;
      if (seedRecipe != null) {
        return RepositoryResult(
          data: seedRecipe,
          source: RepositoryDataSource.seed,
          warning: _warning(error),
        );
      }
      throw _repositoryError(
        'Detail resep tidak tersedia dari API, cache, atau seed.',
        error,
      );
    }
  }

  Future<List<Recipe>> getCommunityRecipes({
    int limit = 20,
    bool refresh = false,
  }) async {
    return (await getCommunityRecipesResult(
      limit: limit,
      refresh: refresh,
    )).data;
  }

  Future<RepositoryResult<List<Recipe>>> getCommunityRecipesResult({
    int limit = 20,
    bool refresh = false,
  }) async {
    final cached = await _readRecipesCache(_communityRecipesKey);
    if (!refresh && cached != null) {
      return RepositoryResult(
        data: cached.take(limit).toList(growable: false),
        source: RepositoryDataSource.cache,
      );
    }

    try {
      final recipes = await _firestore.getCommunityRecipes(limit: limit);
      await _writeRecipesCache(
        _communityRecipesKey,
        'community_recipes',
        recipes,
      );
      return RepositoryResult(
        data: recipes,
        source: RepositoryDataSource.remote,
      );
    } catch (error) {
      if (cached != null) {
        return RepositoryResult(
          data: cached.take(limit).toList(growable: false),
          source: RepositoryDataSource.cache,
          warning: _warning(error),
        );
      }
      throw _repositoryError(
        'Resep komunitas tidak tersedia dari Firestore atau cache.',
        error,
      );
    }
  }

  Future<RepositoryResult<CommunityRecipePage>> getCommunityRecipesPageResult({
    int limit = 12,
    Object? startAfter,
  }) async {
    if (limit < 1) {
      throw ArgumentError('Limit harus lebih besar dari 0.');
    }

    try {
      final page = await _firestore.getCommunityRecipesPage(
        limit: limit,
        startAfter: startAfter,
      );
      if (startAfter == null) {
        await _writeRecipesCache(
          _communityRecipesKey,
          'community_recipes',
          page.items,
        );
      } else {
        for (final recipe in page.items) {
          await _upsertRecipeCache(
            _communityRecipesKey,
            'community_recipes',
            recipe,
          );
        }
      }
      return RepositoryResult(data: page, source: RepositoryDataSource.remote);
    } catch (error) {
      if (startAfter == null) {
        final cached = await _readRecipesCache(_communityRecipesKey);
        if (cached != null) {
          return RepositoryResult(
            data: CommunityRecipePage(
              items: cached.take(limit).toList(growable: false),
              hasMore: false,
            ),
            source: RepositoryDataSource.cache,
            warning: _warning(error),
          );
        }
      }
      throw _repositoryError(
        'Halaman resep komunitas tidak tersedia dari Firestore atau cache.',
        error,
      );
    }
  }

  Future<List<Recipe>> getMyRecipes(String uid, {bool refresh = false}) async {
    return (await getMyRecipesResult(uid, refresh: refresh)).data;
  }

  Future<RepositoryResult<List<Recipe>>> getMyRecipesResult(
    String uid, {
    bool refresh = false,
  }) async {
    final key = 'my_recipes:$uid';
    final cached = await _readRecipesCache(key);
    if (!refresh && cached != null) {
      return RepositoryResult(data: cached, source: RepositoryDataSource.cache);
    }

    try {
      final recipes = await _firestore.getMyRecipes(uid);
      await _writeRecipesCache(key, 'my_recipes', recipes);
      return RepositoryResult(
        data: recipes,
        source: RepositoryDataSource.remote,
      );
    } catch (error) {
      if (cached != null) {
        return RepositoryResult(
          data: cached,
          source: RepositoryDataSource.cache,
          warning: _warning(error),
        );
      }
      throw _repositoryError(
        'Resep milik pengguna tidak tersedia dari Firestore atau cache.',
        error,
      );
    }
  }

  Future<List<Recipe>> getExploreRecipes({bool refresh = false}) async {
    List<Recipe> community = const <Recipe>[];
    List<Recipe> api = const <Recipe>[];
    Object? firstError;

    try {
      community = await getCommunityRecipes(refresh: refresh);
    } catch (error) {
      firstError ??= error;
    }
    try {
      api = await getAllApiRecipes(refresh: refresh);
    } catch (error) {
      firstError ??= error;
    }

    if (community.isEmpty && api.isEmpty && firstError != null) {
      throw _repositoryError(
        'Tidak ada resep yang dapat ditampilkan.',
        firstError,
      );
    }
    return <Recipe>[...community, ...api];
  }

  Future<Recipe> getRecipeDetail({
    required RecipeSource source,
    required String id,
    bool refresh = false,
  }) async {
    if (source == RecipeSource.api) {
      return getApiRecipeDetail(id, refresh: refresh);
    }

    final cached = await _readRecipeCache('community_recipe:$id');
    if (!refresh && cached != null) return cached;

    try {
      final recipe = await _firestore.getCommunityRecipe(id);
      if (recipe == null) {
        throw _repositoryError('Resep komunitas tidak ditemukan.', null);
      }
      await _writeRecipeCache(
        'community_recipe:$id',
        'community_recipe_detail',
        recipe,
      );
      return recipe;
    } catch (error) {
      if (cached != null) return cached;
      throw _repositoryError('Detail resep komunitas tidak tersedia.', error);
    }
  }

  Future<String> saveRecipe(Recipe recipe) async {
    try {
      final id = await _firestore.createRecipe(recipe);
      final saved = recipe.copyWith(id: id);
      await _upsertRecipeCache(
        _communityRecipesKey,
        'community_recipes',
        saved,
      );
      if (saved.ownerId != null) {
        await _upsertRecipeCache(
          'my_recipes:${saved.ownerId}',
          'my_recipes',
          saved,
        );
      }
      await _writeRecipeCache(
        'community_recipe:$id',
        'community_recipe_detail',
        saved,
      );
      return id;
    } catch (error) {
      throw _repositoryError('Resep gagal disimpan.', error);
    }
  }

  Future<void> updateRecipe(Recipe recipe) async {
    try {
      await _firestore.updateRecipe(recipe);
      await _replaceRecipeCache(
        _communityRecipesKey,
        'community_recipes',
        recipe,
      );
      if (recipe.ownerId != null) {
        await _replaceRecipeCache(
          'my_recipes:${recipe.ownerId}',
          'my_recipes',
          recipe,
        );
      }
      await _writeRecipeCache(
        'community_recipe:${recipe.id}',
        'community_recipe_detail',
        recipe,
      );
    } catch (error) {
      throw _repositoryError('Perubahan resep gagal disimpan.', error);
    }
  }

  Future<void> deleteRecipe(String id) async {
    final communityCache = await _readRecipesCache(_communityRecipesKey);
    Recipe? knownRecipe;
    if (communityCache != null) {
      for (final recipe in communityCache) {
        if (recipe.id == id) {
          knownRecipe = recipe;
          break;
        }
      }
    }
    knownRecipe ??= await _readRecipeCache('community_recipe:$id');
    knownRecipe ??= await _readCommunityRecipeForCacheCleanup(id);

    try {
      await _firestore.deleteRecipe(id);
      await _removeRecipeFromCache(_communityRecipesKey, id);
      if (knownRecipe?.ownerId != null) {
        await _removeRecipeFromCache('my_recipes:${knownRecipe!.ownerId}', id);
      }
      await _cache.delete('community_recipe:$id');
    } catch (error) {
      throw _repositoryError('Resep gagal dihapus.', error);
    }
  }

  Future<List<Category>?> _readCategoriesCache() async {
    final data = await _safeReadJson(_categoriesKey);
    if (data is! List) return null;
    return data
        .whereType<Map>()
        .map((item) => Category.fromMap(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<List<Recipe>?> _readRecipesCache(String key) async {
    final data = await _safeReadJson(key);
    if (data is! List) return null;
    return data
        .whereType<Map>()
        .map(
          (item) => Recipe.fromJson(
            Map<String, dynamic>.from(item),
            defaultSource: RecipeSource.api,
          ),
        )
        .toList(growable: false);
  }

  Future<RecipePage<Recipe>?> _readRecipePageCache(String key) async {
    final data = await _safeReadJson(key);
    if (data is! Map) return null;
    final map = Map<String, dynamic>.from(data);
    final rawItems = map['items'];
    if (rawItems is! List) return null;

    final items = rawItems
        .whereType<Map>()
        .map(
          (item) => Recipe.fromJson(
            Map<String, dynamic>.from(item),
            defaultSource: RecipeSource.api,
          ),
        )
        .toList(growable: false);
    return RecipePage<Recipe>(
      items: items,
      currentPage: int.tryParse('${map['currentPage']}') ?? 1,
      totalItems: int.tryParse('${map['totalItems']}'),
      totalPages: int.tryParse('${map['totalPages']}'),
      hasNextPage: map['hasNextPage'] == true,
      hasPreviousPage: map['hasPreviousPage'] == true,
    );
  }

  Future<Recipe?> _readRecipeCache(String key) async {
    final data = await _safeReadJson(key);
    if (data is! Map) return null;
    return Recipe.fromJson(
      Map<String, dynamic>.from(data),
      defaultSource: RecipeSource.api,
    );
  }

  Future<Object?> _safeReadJson(String key) async {
    try {
      return await _cache.getJson(key);
    } catch (_) {
      return null;
    }
  }

  Future<List<Recipe>> _readSeedRecipes() async {
    try {
      final content = await _assetBundle.loadString(
        'assets/seed/recipes_seed.json',
      );
      final decoded = jsonDecode(content);
      if (decoded is! List) {
        throw const FormatException('Seed bukan array JSON.');
      }
      return decoded
          .whereType<Map>()
          .map(
            (item) => Recipe.fromJson(<String, dynamic>{
              ...Map<String, dynamic>.from(item),
              'source': RecipeSource.api.name,
              'sourceName': ApiConfig.sourceName,
              'sourceUrl': ApiConfig.sourceUrl,
            }),
          )
          .toList(growable: false);
    } catch (error) {
      throw _repositoryError('Seed resep tidak dapat dibaca.', error);
    }
  }

  Future<void> _writeRecipesCache(
    String key,
    String type,
    List<Recipe> recipes,
  ) {
    return _writeCache(
      key: key,
      type: type,
      payload: recipes.map((recipe) => recipe.toJson()).toList(),
    );
  }

  Future<void> _writeRecipePageCache(
    String key,
    String type,
    RecipePage<Recipe> page,
  ) {
    return _writeCache(
      key: key,
      type: type,
      payload: <String, dynamic>{
        'items': page.items.map((recipe) => recipe.toJson()).toList(),
        'currentPage': page.currentPage,
        'totalItems': page.totalItems,
        'totalPages': page.totalPages,
        'hasNextPage': page.hasNextPage,
        'hasPreviousPage': page.hasPreviousPage,
      },
    );
  }

  Future<void> _writeRecipeCache(String key, String type, Recipe recipe) {
    return _writeCache(key: key, type: type, payload: recipe.toJson());
  }

  Future<void> _writeCache({
    required String key,
    required String type,
    required Object payload,
  }) async {
    try {
      await _cache.putJson(key: key, type: type, payload: payload);
    } catch (_) {
      // Remote data remains usable if the local cache cannot be updated.
    }
  }

  Future<void> _upsertRecipeCache(
    String key,
    String type,
    Recipe recipe,
  ) async {
    final current = await _readRecipesCache(key) ?? <Recipe>[];
    final withoutCurrent = current
        .where((item) => item.id != recipe.id)
        .toList();
    await _writeRecipesCache(key, type, <Recipe>[recipe, ...withoutCurrent]);
  }

  Future<void> _replaceRecipeCache(
    String key,
    String type,
    Recipe recipe,
  ) async {
    final current = await _readRecipesCache(key);
    if (current == null) return;
    final updated = current
        .map((item) => item.id == recipe.id ? recipe : item)
        .toList(growable: false);
    await _writeRecipesCache(key, type, updated);
  }

  Future<void> _removeRecipeFromCache(String key, String id) async {
    final current = await _readRecipesCache(key);
    if (current == null) return;
    await _writeRecipesCache(
      key,
      'recipes',
      current.where((recipe) => recipe.id != id).toList(growable: false),
    );
  }

  Future<Recipe?> _readCommunityRecipeForCacheCleanup(String id) async {
    try {
      return await _firestore.getCommunityRecipe(id);
    } catch (_) {
      return null;
    }
  }

  RepositoryException _repositoryError(
    String message,
    Object? error, {
    Object? cause,
  }) {
    if (error is RepositoryException) return error;
    return RepositoryException(message, cause: cause ?? error);
  }

  String _warning(Object error) => error.toString();
}
