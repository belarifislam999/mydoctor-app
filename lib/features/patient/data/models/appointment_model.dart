import '../../domain/entities/appointment.dart';

class AppointmentModel extends Appointment {
  const AppointmentModel({
    required super.id,
    required super.doctorName,
    required super.specialization,
    required super.date,
    required super.time,
    required super.status,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    return AppointmentModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
      doctorName: (json['doctor_name'] ?? json['doctor'] ?? '').toString(),
      specialization: (json['specialization'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? json['start_time'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
    );
  }
}
