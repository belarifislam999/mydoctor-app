class AppUser {
  const AppUser({
    required this.token,
    required this.role,
    required this.username,
    required this.fullName,
    required this.email,
  });

  final String token;
  final String role;
  final String username;
  final String fullName;
  final String email;

  bool get isDoctor => role == 'doctor';
  bool get isPatient => role == 'patient';
}
