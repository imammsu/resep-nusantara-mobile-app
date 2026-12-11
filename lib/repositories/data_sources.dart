import '../models/category.dart';
import '../models/community_recipe_page.dart';
import '../models/favorite_item.dart';
import '../models/note.dart';
import '../models/recipe.dart';
import '../models/recipe_page.dart';
import '../models/user_profile.dart';

abstract interface class RecipeRemoteDataSource {
  Future<List<Category>> fetchCategories();

  Future<List<Recipe>> fetchAllRecipes();

  Future<RecipePage<Recipe>> fetchRecipesPage({int page = 1, int limit = 12});

  Future<Recipe> fetchRecipeDetail(String slug);
}

abstract interface class CommunityDataSource {
  Future<List<Recipe>> getCommunityRecipes({int limit = 20});

  Future<CommunityRecipePage> getCommunityRecipesPage({
    int limit = 12,
    Object? startAfter,
  });

  Future<List<Recipe>> getMyRecipes(String uid);

  Future<Recipe?> getCommunityRecipe(String id);

  Future<String> createRecipe(Recipe recipe);

  Future<void> updateRecipe(Recipe recipe);

  Future<void> deleteRecipe(String recipeId);

  Future<List<FavoriteItem>> getFavorites(String uid);

  Future<void> saveFavorite(String uid, FavoriteItem item);

  Future<void> removeFavorite(String uid, String key);

  Future<Note?> getNote(String uid, String key);

  Future<void> saveNote(String uid, String key, String text);

  Future<UserProfile?> getProfile(String uid);
}

abstract interface class PersonalNotesDataSource {
  Future<List<Note>> getNotes(String uid);

  Future<void> saveNoteEntry(String uid, Note note);

  Future<void> deleteNote(String uid, String key);
}

abstract interface class CacheDataSource {
  Future<void> putJson({
    required String key,
    required String type,
    required Object? payload,
  });

  Future<Object?> getJson(String key);

  Future<void> delete(String key);
}

abstract interface class CacheClearDataSource {
  Future<void> clearAll();
}
