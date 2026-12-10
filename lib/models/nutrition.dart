import 'model_parsers.dart';

class Nutrition {
  const Nutrition({
    this.serving,
    this.calories,
    this.protein,
    this.fat,
    this.carbohydrates,
    this.notes,
  });

  final String? serving;
  final double? calories;
  final double? protein;
  final double? fat;
  final double? carbohydrates;
  final String? notes;

  factory Nutrition.fromJson(Map<String, dynamic> json) =>
      Nutrition.fromMap(json);

  factory Nutrition.fromMap(Map<String, dynamic> map) {
    return Nutrition(
      serving: stringOrNull(map['serving']),
      calories: doubleOrNull(map['calories']),
      protein: doubleOrNull(map['protein']),
      fat: doubleOrNull(map['fat']),
      carbohydrates: doubleOrNull(map['carbohydrates'] ?? map['carbs']),
      notes: stringOrNull(map['notes'] ?? map['rawText']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'serving': serving,
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbohydrates': carbohydrates,
      'notes': notes,
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
