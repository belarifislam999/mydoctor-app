class Doctor {
  const Doctor({
    required this.id,
    required this.fullName,
    required this.specialization,
    required this.wilaya,
    required this.commune,
    required this.bio,
    required this.fee,
    required this.isAvailable,
    required this.phone,
    required this.photoUrl,
  });

  final int id;
  final String fullName;
  final String specialization;
  final String wilaya;
  final String commune;
  final String bio;
  final double fee;
  final bool isAvailable;
  final String phone;
  final String? photoUrl;
}
