import 'model_parsers.dart';

class Ingredient {
  const Ingredient({
    required this.name,
    this.amount,
    this.unit,
    this.notes,
    this.rawText,
  });

  final String name;
  final double? amount;
  final String? unit;
  final String? notes;
  final String? rawText;

  factory Ingredient.fromJson(Map<String, dynamic> json) =>
      Ingredient.fromMap(json);

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      name:
          stringOrNull(map['name'] ?? map['ingredient']) ??
          stringOrNull(map['rawText'] ?? map['raw_text']) ??
          '',
      amount: doubleOrNull(map['amount'] ?? map['quantity']),
      unit: stringOrNull(map['unit']),
      notes: stringOrNull(map['notes'] ?? map['note']),
      rawText: stringOrNull(map['rawText'] ?? map['raw_text']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'amount': amount,
      'unit': unit,
      'notes': notes,
      'rawText': rawText,
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
