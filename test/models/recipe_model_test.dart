import 'package:flutter_test/flutter_test.dart';
import 'package:resep_nusantara/models/models.dart';

void main() {
  group('Recipe contract', () {
    test('parses API values with tolerant numeric conversion', () {
      final recipe = Recipe.fromJson(<String, dynamic>{
        'slug': 'rendang-daging-khas-minang',
        'name': 'Rendang Daging',
        'category': <String, dynamic>{'slug': 'daging', 'name': 'Daging'},
        'difficulty': 'MEDIUM',
        'spicinessLevel': '3',
        'prepTimeMinutes': '30',
        'servings': '4',
        'ingredients': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'Daging sapi',
            'amount': '500',
            'unit': 'gram',
          },
        ],
        'nutrition': <String, dynamic>{'calories': 580, 'protein': '45'},
      });

      expect(recipe.source, RecipeSource.api);
      expect(recipe.id, 'rendang-daging-khas-minang');
      expect(recipe.categorySlug, 'daging');
      expect(recipe.difficulty, RecipeDifficulty.medium);
      expect(recipe.spicinessLevel, 3);
      expect(recipe.prepTimeMinutes, 30);
      expect(recipe.servings, 4);
      expect(recipe.ingredientGroups.single.name, 'Bahan');
      expect(recipe.ingredientGroups.single.ingredients.single.amount, 500);
      expect(recipe.nutrition?.calories, 580);
      expect(recipe.nutrition?.protein, 45);
      expect(recipe.favoriteKey, 'api:rendang-daging-khas-minang');
    });

    test('round-trips a community recipe through Firestore shape', () {
      final original = Recipe(
        source: RecipeSource.user,
        id: 'recipe-1',
        name: 'Soto Komunitas',
        origin: 'Sumatera Barat',
        difficulty: RecipeDifficulty.easy,
        servings: 3,
        ownerId: 'user-1',
        ownerName: 'Anggota A',
        ingredientGroups: const <IngredientGroup>[
          IngredientGroup(
            name: 'Bahan',
            orderIndex: 0,
            ingredients: <Ingredient>[
              Ingredient(name: 'Ayam', amount: 1, unit: 'ekor'),
            ],
          ),
        ],
        steps: const <RecipeStep>[
          RecipeStep(
            stepNumber: 1,
            title: 'Rebus',
            instruction: 'Rebus ayam sampai matang.',
          ),
        ],
      );

      final saved = original.toFirestoreMap();
      final restored = Recipe.fromFirestoreMap('recipe-1', saved);

      expect(saved.containsKey('ingredients'), isTrue);
      expect(saved.containsKey('ingredientGroups'), isFalse);
      expect(restored.source, RecipeSource.user);
      expect(restored.id, 'recipe-1');
      expect(restored.ownerId, 'user-1');
      expect(restored.ingredientGroups.single.ingredients.single.name, 'Ayam');
      expect(restored.steps.single.instruction, 'Rebus ayam sampai matang.');
    });
  });

  group('RecipeFilter contract', () {
    test('matches source, region, and search query', () {
      final recipe = Recipe(
        source: RecipeSource.user,
        id: 'recipe-1',
        name: 'Soto Minang',
        origin: 'Sumatera Barat',
        ownerName: 'Anggota A',
      );
      const filter = RecipeFilter(
        query: 'minang',
        wilayah: 'Sumatera',
        sourceFilter: RecipeSourceFilter.community,
      );

      expect(filter.matches(recipe), isTrue);
      expect(filter.activeCount, 3);
    });

    test('matches grouped spiciness levels', () {
      final mediumRecipe = Recipe(
        source: RecipeSource.api,
        id: 'medium',
        name: 'Soto',
        spicinessLevel: 2,
      );
      final spicyRecipe = Recipe(
        source: RecipeSource.api,
        id: 'spicy',
        name: 'Rendang',
        spicinessLevel: 4,
      );

      const mediumFilter = RecipeFilter(
        spiciness: RecipeSpicinessFilter.medium,
      );
      const spicyFilter = RecipeFilter(spiciness: RecipeSpicinessFilter.spicy);

      expect(mediumFilter.matches(mediumRecipe), isTrue);
      expect(mediumFilter.matches(spicyRecipe), isFalse);
      expect(spicyFilter.matches(spicyRecipe), isTrue);
    });
  });
}
