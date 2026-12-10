/// Small parsing helpers shared by the data models.
///
/// The REST API is not fully consistent about numeric and date values, so
/// models should use these helpers instead of casting API values directly.
String? stringOrNull(Object? value) {
  if (value == null) return null;
  final result = value.toString().trim();
  return result.isEmpty ? null : result;
}

double? doubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

int? intOrNull(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim()) ??
      double.tryParse(value.toString().trim())?.toInt();
}

bool? boolOrNull(Object? value) {
  if (value is bool) return value;
  if (value == null) return null;
  switch (value.toString().trim().toLowerCase()) {
    case 'true':
    case '1':
      return true;
    case 'false':
    case '0':
      return false;
    default:
      return null;
  }
}

DateTime? dateTimeOrNull(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is String) return DateTime.tryParse(value);

  // Firestore Timestamp exposes toDate(), but models do not need to import
  // cloud_firestore just to read it.
  try {
    final dynamic candidate = value;
    final converted = candidate.toDate();
    if (converted is DateTime) return converted;
  } catch (_) {
    // Return null for unsupported date representations.
  }
  return null;
}

Map<String, dynamic> mapOrEmpty(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return <String, dynamic>{};
}

List<Object?> listOrEmpty(Object? value) {
  if (value is List) return List<Object?>.from(value);
  return const <Object?>[];
}
