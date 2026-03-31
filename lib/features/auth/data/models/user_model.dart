import '../../domain/entities/app_user.dart';

class UserModel extends AppUser {
  const UserModel({
    required super.token,
    required super.role,
    required super.username,
    required super.fullName,
    required super.email,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      token: (json['token'] ?? '').toString(),
      role: (json['role'] ?? 'patient').toString(),
      username: (json['username'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
    );
  }

  factory UserModel.fromStorage(Map<String, String> json) {
    return UserModel(
      token: json['token'] ?? '',
      role: json['role'] ?? 'patient',
      username: json['username'] ?? '',
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
    );
  }
}
