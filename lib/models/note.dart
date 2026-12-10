import 'model_parsers.dart';

class Note {
  const Note({required this.key, required this.text, this.updatedAt});

  final String key;
  final String text;
  final DateTime? updatedAt;

  factory Note.fromJson(Map<String, dynamic> json) => Note.fromMap(json);

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      key: stringOrNull(map['key']) ?? '',
      text: map['text']?.toString() ?? '',
      updatedAt: dateTimeOrNull(map['updatedAt'] ?? map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{'key': key, 'text': text, 'updatedAt': updatedAt};
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['updatedAt'] = updatedAt?.toIso8601String();
    return map;
  }
}
