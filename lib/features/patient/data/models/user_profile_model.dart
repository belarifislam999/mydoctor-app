import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.username,
    required super.fullName,
    required super.email,
    required super.phoneNumber,
    required super.role,
    required super.wilaya,
    required super.commune,
    required super.specialization,
    required super.bio,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      username: (json['username'] ?? '').toString(),
      fullName: (
        json['full_name'] ??
        [
          (json['first_name'] ?? '').toString().trim(),
          (json['last_name'] ?? '').toString().trim(),
        ].where((item) => item.isNotEmpty).join(' ')
      ).toString(),
      email: (json['email'] ?? '').toString(),
      phoneNumber: (json['phone_number'] ?? '').toString(),
      role: (json['role'] ?? 'patient').toString(),
      wilaya: (json['wilaya'] ?? '').toString(),
      commune: (json['commune'] ?? '').toString(),
      specialization: (json['specialization'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
    );
  }
}
