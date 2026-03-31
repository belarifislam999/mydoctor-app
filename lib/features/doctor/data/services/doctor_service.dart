import '../../../../core/network/api_client.dart';
import '../../../patient/data/models/appointment_model.dart';
import '../../../patient/data/models/time_slot_model.dart';

class DoctorService {
  DoctorService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<AppointmentModel>> getAppointments(String token) async {
    final response = await _apiClient.getList('/doctor/appointments/', token: token);
    return response
        .map((item) => AppointmentModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> updateAppointmentStatus({
    required String token,
    required int appointmentId,
    required String status,
    String doctorNotes = '',
  }) async {
    await _apiClient.postJson(
      '/doctor/appointments/$appointmentId/status/',
      token: token,
      body: {
        'status': status,
        'doctor_notes': doctorNotes,
      },
    );
  }

  Future<List<TimeSlotModel>> getSlots(String token) async {
    final response = await _apiClient.getList('/doctor/slots/', token: token);
    return response
        .map((item) => TimeSlotModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> createSlot({
    required String token,
    required String date,
    required String startTime,
    required String endTime,
  }) async {
    await _apiClient.postJson(
      '/doctor/slots/',
      token: token,
      body: {
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
      },
    );
  }
}
