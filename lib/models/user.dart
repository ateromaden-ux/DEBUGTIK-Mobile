import 'dart:convert';

/// Model user dari API Laravel.
/// Field dari API: id, name, email, kelas, no_hp, foto_profil, active, last_login, created_at
class User {
  final int id;
  final String name;
  final String email;
  final String? kelas;
  final String? noHp;
  final String? fotoProfil;
  final bool active;
  final DateTime? lastLogin;
  final DateTime createdAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.kelas,
    this.noHp,
    this.fotoProfil,
    required this.active,
    this.lastLogin,
    required this.createdAt,
  });

  User copyWith({
    int? id,
    String? name,
    String? email,
    String? kelas,
    String? noHp,
    String? fotoProfil,
    bool? active,
    DateTime? lastLogin,
    DateTime? createdAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      kelas: kelas ?? this.kelas,
      noHp: noHp ?? this.noHp,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      active: active ?? this.active,
      lastLogin: lastLogin ?? this.lastLogin,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Parse dari JSON response API Laravel.
  static User fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      kelas: json['kelas'] as String?,
      noHp: json['no_hp'] as String?,
      fotoProfil: json['foto_profil'] as String?,
      active: json['active'] == 1 || json['active'] == true,
      lastLogin: json['last_login'] != null
          ? DateTime.parse(json['last_login'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'kelas': kelas,
      'no_hp': noHp,
      'foto_profil': fotoProfil,
      'active': active ? 1 : 0,
      'last_login': lastLogin?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Convert ke JSON string untuk disimpan di shared_preferences.
  String toJsonString() => jsonEncode(toJson());

  /// Parse dari JSON string yang disimpan di shared_preferences.
  static User fromJsonString(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return fromJson(json);
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email, kelas: $kelas)';
  }

  String get firstName => name.split(' ').first;

  String get initials {
    final names = name.split(' ');
    if (names.length >= 2) {
      return (names[0][0] + names[1][0]).toUpperCase();
    }
    return names[0][0].toUpperCase();
  }
}