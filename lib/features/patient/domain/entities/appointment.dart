class Appointment {
  const Appointment({
    required this.id,
    required this.doctorName,
    required this.specialization,
    required this.date,
    required this.time,
    required this.status,
  });

  final int id;
  final String doctorName;
  final String specialization;
  final String date;
  final String time;
  final String status;
}
