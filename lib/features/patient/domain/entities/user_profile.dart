class UserProfile {
  const UserProfile({
    required this.username,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    required this.wilaya,
    required this.commune,
    required this.specialization,
    required this.bio,
  });

  final String username;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String role;
  final String wilaya;
  final String commune;
  final String specialization;
  final String bio;
}
