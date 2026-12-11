import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:resep_nusantara/models/models.dart';
import 'package:resep_nusantara/repositories/data_sources.dart';
import 'package:resep_nusantara/repositories/favorite_repository.dart';
import 'package:resep_nusantara/repositories/recipe_repository.dart';

void main() {
  test('RecipeRepository caches API recipes and falls back to cache', () async {
    final api = FakeRecipeApi();
    final cache = FakeCache();
    final repository = RecipeRepository(
      api: api,
      firestore: FakeCommunitySource(),
      cache: cache,
    );

    final remote = await repository.getAllApiRecipesResult();
    expect(remote.source, RepositoryDataSource.remote);
    expect(remote.data.single.id, 'recipe-api');

    api.shouldFail = true;
    final fallback = await repository.getAllApiRecipesResult(refresh: true);

    expect(fallback.source, RepositoryDataSource.cache);
    expect(fallback.isStale, isTrue);
    expect(fallback.data.single.name, 'Resep API');
  });

  test('RecipeRepository falls back to the bundled seed', () async {
    final api = FakeRecipeApi()..shouldFail = true;
    final result = await RecipeRepository(
      api: api,
      firestore: FakeCommunitySource(),
      cache: FakeCache(),
      assetBundle: StringAssetBundle(
        jsonEncode(<Map<String, dynamic>>[
          <String, dynamic>{
            'source': 'api',
            'slug': 'seed-recipe',
            'name': 'Resep Seed',
          },
        ]),
      ),
    ).getAllApiRecipesResult(refresh: true);

    expect(result.source, RepositoryDataSource.seed);
    expect(result.data, hasLength(1));
    expect(result.data.first.source, RecipeSource.api);
  });

  test('RecipeRepository puts community writes into relevant caches', () async {
    final firestore = FakeCommunitySource();
    final repository = RecipeRepository(
      api: FakeRecipeApi(),
      firestore: firestore,
      cache: FakeCache(),
    );
    final recipe = Recipe(
      source: RecipeSource.user,
      id: '',
      name: 'Resep Komunitas',
      ownerId: 'user-1',
      ownerName: 'User Satu',
      ingredientGroups: const <IngredientGroup>[
        IngredientGroup(
          name: 'Bahan',
          orderIndex: 0,
          ingredients: <Ingredient>[
            Ingredient(name: 'Beras', amount: 1, unit: 'gelas'),
          ],
        ),
      ],
      steps: const <RecipeStep>[
        RecipeStep(
          stepNumber: 1,
          title: 'Masak',
          instruction: 'Masak sampai matang.',
        ),
      ],
    );

    final id = await repository.saveRecipe(recipe);

    expect(id, 'community-1');
    expect(firestore.savedRecipes.single.name, 'Resep Komunitas');
  });

  test('RecipeRepository loads community recipes with a cursor', () async {
    final firestore = FakeCommunitySource()
      ..savedRecipes.addAll(
        List<Recipe>.generate(
          3,
          (index) => Recipe(
            source: RecipeSource.user,
            id: 'community-$index',
            name: 'Resep $index',
          ),
        ),
      );
    final repository = RecipeRepository(
      api: FakeRecipeApi(),
      firestore: firestore,
      cache: FakeCache(),
    );

    final first = await repository.getCommunityRecipesPageResult(limit: 2);
    final second = await repository.getCommunityRecipesPageResult(
      limit: 2,
      startAfter: first.data.cursor,
    );

    expect(first.source, RepositoryDataSource.remote);
    expect(first.data.items.map((recipe) => recipe.id), [
      'community-0',
      'community-1',
    ]);
    expect(first.data.hasMore, isTrue);
    expect(second.data.items.single.id, 'community-2');
    expect(second.data.hasMore, isFalse);
  });

  test('FavoriteRepository synchronizes remote favorite and cache', () async {
    final firestore = FakeCommunitySource();
    final repository = FavoriteRepository(
      firestore: firestore,
      cache: FakeCache(),
    );
    final item = FavoriteItem(
      key: 'api:recipe-api',
      source: RecipeSource.api,
      id: 'recipe-api',
      name: 'Resep API',
      savedAt: DateTime(2026),
    );

    await repository.saveFavorite('user-1', item);
    final favorites = await repository.getFavorites('user-1');

    expect(favorites.single.key, item.key);
    expect(firestore.savedFavorites.single.key, item.key);
  });
}

class FakeRecipeApi implements RecipeRemoteDataSource {
  bool shouldFail = false;

  final recipe = const Recipe(
    source: RecipeSource.api,
    id: 'recipe-api',
    name: 'Resep API',
  );

  @override
  Future<List<Category>> fetchCategories() async {
    if (shouldFail) throw Exception('API down');
    return const <Category>[Category(name: 'Kategori', slug: 'kategori')];
  }

  @override
  Future<List<Recipe>> fetchAllRecipes() async {
    if (shouldFail) throw Exception('API down');
    return <Recipe>[recipe];
  }

  @override
  Future<RecipePage<Recipe>> fetchRecipesPage({
    int page = 1,
    int limit = 12,
  }) async {
    if (shouldFail) throw Exception('API down');
    final items = page == 1 ? <Recipe>[recipe] : <Recipe>[];
    return RecipePage<Recipe>(
      items: items,
      currentPage: page,
      totalItems: 1,
      totalPages: 1,
      hasNextPage: false,
      hasPreviousPage: page > 1,
    );
  }

  @override
  Future<Recipe> fetchRecipeDetail(String slug) async {
    if (shouldFail) throw Exception('API down');
    return recipe;
  }
}

class FakeCommunitySource implements CommunityDataSource {
  final List<Recipe> savedRecipes = <Recipe>[];
  final List<FavoriteItem> savedFavorites = <FavoriteItem>[];
  final Map<String, Note> notes = <String, Note>{};

  @override
  Future<UserProfile?> getProfile(String uid) async => null;

  @override
  Future<List<Recipe>> getCommunityRecipes({int limit = 20}) async {
    return savedRecipes.take(limit).toList(growable: false);
  }

  @override
  Future<CommunityRecipePage> getCommunityRecipesPage({
    int limit = 12,
    Object? startAfter,
  }) async {
    final start = startAfter is int ? startAfter : 0;
    final items = savedRecipes.skip(start).take(limit).toList(growable: false);
    final end = start + items.length;
    return CommunityRecipePage(
      items: items,
      hasMore: end < savedRecipes.length,
      cursor: end,
    );
  }

  @override
  Future<List<Recipe>> getMyRecipes(String uid) async {
    return savedRecipes
        .where((recipe) => recipe.ownerId == uid)
        .toList(growable: false);
  }

  @override
  Future<Recipe?> getCommunityRecipe(String id) async {
    for (final recipe in savedRecipes) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  @override
  Future<String> createRecipe(Recipe recipe) async {
    final saved = recipe.copyWith(id: 'community-1');
    savedRecipes.add(saved);
    return saved.id;
  }

  @override
  Future<void> updateRecipe(Recipe recipe) async {
    final index = savedRecipes.indexWhere((item) => item.id == recipe.id);
    if (index >= 0) savedRecipes[index] = recipe;
  }

  @override
  Future<void> deleteRecipe(String recipeId) async {
    savedRecipes.removeWhere((recipe) => recipe.id == recipeId);
  }

  @override
  Future<List<FavoriteItem>> getFavorites(String uid) async {
    return List<FavoriteItem>.unmodifiable(savedFavorites);
  }

  @override
  Future<void> saveFavorite(String uid, FavoriteItem item) async {
    savedFavorites.removeWhere((favorite) => favorite.key == item.key);
    savedFavorites.add(item);
  }

  @override
  Future<void> removeFavorite(String uid, String key) async {
    savedFavorites.removeWhere((favorite) => favorite.key == key);
  }

  @override
  Future<Note?> getNote(String uid, String key) async => notes[key];

  @override
  Future<void> saveNote(String uid, String key, String text) async {
    notes[key] = Note(key: key, text: text);
  }
}

class FakeCache implements CacheDataSource {
  final Map<String, Object?> values = <String, Object?>{};

  @override
  Future<Object?> getJson(String key) async => values[key];

  @override
  Future<void> putJson({
    required String key,
    required String type,
    required Object? payload,
  }) async {
    values[key] = payload;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

class StringAssetBundle extends CachingAssetBundle {
  StringAssetBundle(this.content);

  final String content;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    return ByteData.sublistView(bytes);
  }
}
