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
  });

  final String key;
  final RecipeSource source;
  final String id;
  final String name;
  final String? imageUrl;
  final String? origin;
  final String? ownerName;
  final DateTime? savedAt;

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
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['savedAt'] = savedAt?.toIso8601String();
    return map;
  }
}
