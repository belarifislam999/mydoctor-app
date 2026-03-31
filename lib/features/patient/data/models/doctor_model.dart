import '../../domain/entities/doctor.dart';

class DoctorModel extends Doctor {
  const DoctorModel({
    required super.id,
    required super.fullName,
    required super.specialization,
    required super.wilaya,
    required super.commune,
    required super.bio,
    required super.fee,
    required super.isAvailable,
    required super.phone,
    required super.photoUrl,
  });

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    return DoctorModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
      fullName: (json['full_name'] ?? '').toString(),
      specialization: (json['specialization'] ?? '').toString(),
      wilaya: (json['wilaya'] ?? '').toString(),
      commune: (json['commune'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      fee: _toDouble(json['fee']),
      isAvailable: json['is_available'] == true,
      phone: (json['phone'] ?? '').toString(),
      photoUrl: json['photo']?.toString(),
    );
  }
}
