import 'model_parsers.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.nama,
    required this.email,
    required this.provider,
    required this.createdAt,
    this.telepon,
    this.photoUrl,
    this.updatedAt,
  });

  final String uid;
  final String nama;
  final String? telepon;
  final String email;
  final String? photoUrl;
  final String provider;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      UserProfile.fromMap(json);

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: stringOrNull(map['uid']) ?? '',
      nama: stringOrNull(map['nama'] ?? map['name']) ?? '',
      telepon: stringOrNull(map['telepon'] ?? map['phone']),
      email: stringOrNull(map['email']) ?? '',
      photoUrl: stringOrNull(map['photoUrl'] ?? map['photo_url']),
      provider: stringOrNull(map['provider']) ?? 'password',
      createdAt: dateTimeOrNull(map['createdAt'] ?? map['created_at']),
      updatedAt: dateTimeOrNull(map['updatedAt'] ?? map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      'nama': nama,
      'telepon': telepon,
      'email': email,
      'photoUrl': photoUrl,
      'provider': provider,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['createdAt'] = createdAt?.toIso8601String();
    map['updatedAt'] = updatedAt?.toIso8601String();
    return map;
  }

  UserProfile copyWith({
    String? uid,
    String? nama,
    String? telepon,
    String? email,
    String? photoUrl,
    String? provider,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      nama: nama ?? this.nama,
      telepon: telepon ?? this.telepon,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      provider: provider ?? this.provider,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
