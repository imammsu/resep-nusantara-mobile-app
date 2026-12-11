import 'package:flutter_test/flutter_test.dart';
import 'package:resep_nusantara/models/models.dart';
import 'package:resep_nusantara/providers/recipe_provider.dart';
import 'package:resep_nusantara/repositories/data_sources.dart';
import 'package:resep_nusantara/repositories/recipe_repository.dart';

void main() {
  late FakeCommunitySource community;
  late RecipeProvider provider;

  setUp(() {
    community = FakeCommunitySource();
    provider = RecipeProvider(
      RecipeRepository(
        api: FakeRecipeApi(),
        firestore: community,
        cache: FakeCache(),
      ),
    )..setUser(uid: 'user-1', ownerName: 'User Satu');
  });

  test(
    'initializes categories and combines community before API recipes',
    () async {
      final loaded = await provider.initializeExplore();

      expect(loaded, isTrue);
      expect(provider.categories, hasLength(1));
      expect(provider.allRecipes, hasLength(2));
      expect(provider.allRecipes.first.source, RecipeSource.user);
      expect(provider.filteredRecipes, hasLength(2));
    },
  );

  test('applies source and query filters to combined recipes', () async {
    await provider.initializeExplore();

    provider.applyFilter(
      const RecipeFilter(sourceFilter: RecipeSourceFilter.api),
    );
    expect(provider.filteredRecipes, hasLength(1));
    expect(provider.filteredRecipes.single.source, RecipeSource.api);

    provider.applyFilter(const RecipeFilter(query: 'komunitas'));
    expect(provider.filteredRecipes, hasLength(1));
    expect(provider.filteredRecipes.single.name, 'Resep Komunitas');
  });

  test('adds a recipe with the active user identity', () async {
    final added = await provider.addRecipe(
      const Recipe(
        source: RecipeSource.api,
        id: '',
        name: 'Resep Baru',
        ingredientGroups: <IngredientGroup>[
          IngredientGroup(
            name: 'Bahan',
            orderIndex: 0,
            ingredients: <Ingredient>[
              Ingredient(name: 'Beras', amount: 1, unit: 'gelas'),
            ],
          ),
        ],
        steps: <RecipeStep>[
          RecipeStep(
            stepNumber: 1,
            title: 'Masak',
            instruction: 'Masak sampai matang.',
          ),
        ],
      ),
    );

    expect(added, isTrue);
    final newRecipe = provider.myRecipes
        .where((recipe) => recipe.name == 'Resep Baru')
        .single;
    expect(newRecipe.ownerId, 'user-1');
    expect(newRecipe.ownerName, 'User Satu');
    expect(
      community.savedRecipes.where((recipe) => recipe.name == 'Resep Baru'),
      hasLength(1),
    );
  });

  test('loads recipes owned by the active user', () async {
    final loaded = await provider.loadMyRecipes();

    expect(loaded, isTrue);
    expect(provider.myRecipes, hasLength(1));
    expect(provider.myRecipes.single.name, 'Resep Komunitas');
    expect(provider.myRecipes.single.ownerId, 'user-1');
  });

  test('deletes an owned recipe from provider state', () async {
    await provider.loadMyRecipes();

    final deleted = await provider.deleteRecipe('community-recipe');

    expect(deleted, isTrue);
    expect(provider.myRecipes, isEmpty);
  });
}

class FakeRecipeApi implements RecipeRemoteDataSource {
  @override
  Future<List<Category>> fetchCategories() async {
    return const <Category>[Category(name: 'Sup & Soto', slug: 'sup-soto')];
  }

  @override
  Future<List<Recipe>> fetchAllRecipes() async {
    return const <Recipe>[
      Recipe(
        source: RecipeSource.api,
        id: 'api-recipe',
        name: 'Resep API',
        origin: 'Jawa',
      ),
    ];
  }

  @override
  Future<RecipePage<Recipe>> fetchRecipesPage({
    int page = 1,
    int limit = 12,
  }) async {
    final items = page == 1
        ? const <Recipe>[
            Recipe(
              source: RecipeSource.api,
              id: 'api-recipe',
              name: 'Resep API',
              origin: 'Jawa',
            ),
          ]
        : const <Recipe>[];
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
    return const Recipe(
      source: RecipeSource.api,
      id: 'api-recipe',
      name: 'Resep API',
    );
  }
}

class FakeCommunitySource implements CommunityDataSource {
  final List<Recipe> savedRecipes = <Recipe>[
    const Recipe(
      source: RecipeSource.user,
      id: 'community-recipe',
      name: 'Resep Komunitas',
      ownerId: 'user-1',
      ownerName: 'User Satu',
    ),
  ];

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
    return savedRecipes.where((recipe) => recipe.id == id).firstOrNull;
  }

  @override
  Future<String> createRecipe(Recipe recipe) async {
    final saved = recipe.copyWith(id: 'new-community-recipe');
    savedRecipes.add(saved);
    return saved.id;
  }

  @override
  Future<void> updateRecipe(Recipe recipe) async {}

  @override
  Future<void> deleteRecipe(String recipeId) async {}

  @override
  Future<List<FavoriteItem>> getFavorites(String uid) async {
    return const <FavoriteItem>[];
  }

  @override
  Future<void> saveFavorite(String uid, FavoriteItem item) async {}

  @override
  Future<void> removeFavorite(String uid, String key) async {}

  @override
  Future<Note?> getNote(String uid, String key) async => null;

  @override
  Future<void> saveNote(String uid, String key, String text) async {}
}

class FakeCache implements CacheDataSource {
  @override
  Future<Object?> getJson(String key) async => null;

  @override
  Future<void> putJson({
    required String key,
    required String type,
    required Object? payload,
  }) async {}

  @override
  Future<void> delete(String key) async {}
}
