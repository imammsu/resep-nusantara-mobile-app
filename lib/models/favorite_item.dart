import 'model_parsers.dart';
import 'recipe.dart';

class FavoriteItem {
  const FavoriteItem({
    required this.key,
    required this.source,
    required this.id,
    required this.name,
    required this.savedAt,
    this.imageUrl,
    this.origin,
    this.ownerName,
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.servings,
    this.difficulty,
    this.spicinessLevel,
    this.calories,
  });

  final String key;
  final RecipeSource source;
  final String id;
  final String name;
  final String? imageUrl;
  final String? origin;
  final String? ownerName;
  final DateTime? savedAt;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int? servings;
  final RecipeDifficulty? difficulty;
  final int? spicinessLevel;
  final double? calories;

  factory FavoriteItem.fromJson(Map<String, dynamic> json) =>
      FavoriteItem.fromMap(json);

  factory FavoriteItem.fromMap(Map<String, dynamic> map) {
    final source = RecipeSourceCode.fromCode(map['source']);
    final id = stringOrNull(map['id']) ?? '';
    return FavoriteItem(
      key: stringOrNull(map['key']) ?? '${source.name}:$id',
      source: source,
      id: id,
      name: stringOrNull(map['name']) ?? 'Tanpa nama',
      imageUrl: stringOrNull(map['imageUrl'] ?? map['image_url']),
      origin: stringOrNull(map['origin']),
      ownerName: stringOrNull(map['ownerName'] ?? map['owner_name']),
      savedAt: dateTimeOrNull(map['savedAt'] ?? map['saved_at']),
      prepTimeMinutes: intOrNull(
        map['prepTimeMinutes'] ?? map['prep_time_minutes'],
      ),
      cookTimeMinutes: intOrNull(
        map['cookTimeMinutes'] ?? map['cook_time_minutes'],
      ),
      servings: intOrNull(map['servings']),
      difficulty: RecipeDifficultyCode.fromCode(map['difficulty']),
      spicinessLevel: intOrNull(map['spicinessLevel'] ?? map['spiciness_level']),
      calories: doubleOrNull(map['calories']),
    );
  }

  factory FavoriteItem.fromRecipe(Recipe recipe, {DateTime? savedAt}) {
    return FavoriteItem(
      key: recipe.favoriteKey,
      source: recipe.source,
      id: recipe.id,
      name: recipe.name,
      imageUrl: recipe.imageUrl,
      origin: recipe.origin,
      ownerName: recipe.ownerName,
      savedAt: savedAt ?? DateTime.now(),
      prepTimeMinutes: recipe.prepTimeMinutes,
      cookTimeMinutes: recipe.cookTimeMinutes,
      servings: recipe.servings,
      difficulty: recipe.difficulty,
      spicinessLevel: recipe.spicinessLevel,
      calories: recipe.nutrition?.calories,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'key': key,
      'source': source.name,
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'origin': origin,
      'ownerName': ownerName,
      'savedAt': savedAt,
      'prepTimeMinutes': prepTimeMinutes,
      'cookTimeMinutes': cookTimeMinutes,
      'servings': servings,
      'difficulty': difficulty?.name,
      'spicinessLevel': spicinessLevel,
      'calories': calories,
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['savedAt'] = savedAt?.toIso8601String();
    return map;
  }
}
