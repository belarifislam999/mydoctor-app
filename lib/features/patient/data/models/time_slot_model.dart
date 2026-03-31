import '../../domain/entities/time_slot.dart';

class TimeSlotModel extends TimeSlot {
  const TimeSlotModel({
    required super.id,
    required super.date,
    required super.time,
    required super.startTime,
    required super.endTime,
    required super.isBooked,
  });

  factory TimeSlotModel.fromJson(Map<String, dynamic> json) {
    return TimeSlotModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0,
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      startTime: (json['start_time'] ?? json['time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      isBooked: json['is_booked'] == true,
    );
  }
}
