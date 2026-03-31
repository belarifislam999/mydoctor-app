import '../../../../core/network/api_client.dart';
import '../models/appointment_model.dart';
import '../models/doctor_model.dart';
import '../models/time_slot_model.dart';
import '../models/user_profile_model.dart';

class PatientService {
  PatientService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<List<DoctorModel>> getDoctors({
    String? search,
    String? wilaya,
    String? specialization,
  }) async {
    final response = await _apiClient.getList(
      '/doctors/',
      query: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (wilaya != null && wilaya.isNotEmpty) 'wilaya': wilaya,
        if (specialization != null && specialization.isNotEmpty) 'specialization': specialization,
      },
    );

    return response
        .map((item) => DoctorModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<AppointmentModel>> getAppointments(String token) async {
    final response = await _apiClient.getList('/appointments/', token: token);
    return response
        .map((item) => AppointmentModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<TimeSlotModel>> getSlots(int doctorId) async {
    final response = await _apiClient.getList('/slots/$doctorId/');
    return response
        .map((item) => TimeSlotModel.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> bookAppointment({
    required String token,
    required int doctorId,
    required int slotId,
    required String reason,
  }) async {
    await _apiClient.postJson(
      '/book/',
      token: token,
      body: {
        'doctor_id': doctorId,
        'slot_id': slotId,
        'reason': reason,
      },
    );
  }

  Future<UserProfileModel> getProfile(String token) async {
    final response = await _apiClient.getJson('/profile/', token: token);
    return UserProfileModel.fromJson(response);
  }

  Future<UserProfileModel> updateProfile({
    required String token,
    required String fullName,
    required String email,
    required String phoneNumber,
  }) async {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final firstName = parts.isNotEmpty ? parts.first : '';
    final lastName = parts.length > 1 ? parts.sublist(1).join(' ') : '';

    final response = await _apiClient.putJson(
      '/profile/',
      token: token,
      body: {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone_number': phoneNumber,
      },
    );

    return UserProfileModel(
      username: '',
      fullName: (response['full_name'] ?? fullName).toString(),
      email: (response['email'] ?? email).toString(),
      phoneNumber: (response['phone_number'] ?? phoneNumber).toString(),
      role: 'patient',
      wilaya: '',
      commune: '',
      specialization: '',
      bio: '',
    );
  }

  Future<String?> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await _apiClient.postJson(
      '/change-password/',
      token: token,
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );

    return response['token']?.toString();
  }
}
