class TimeSlot {
  const TimeSlot({
    required this.id,
    required this.date,
    required this.time,
    required this.startTime,
    required this.endTime,
    required this.isBooked,
  });

  final int id;
  final String date;
  final String time;
  final String startTime;
  final String endTime;
  final bool isBooked;
}
