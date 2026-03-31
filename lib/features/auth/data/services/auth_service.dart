import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _apiClient = apiClient ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage();

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<UserModel> login({
    required String identifier,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      '/login/',
      body: {
        'username': identifier,
        'email': identifier,
        'phone': identifier,
        'password': password,
      },
    );

    final user = UserModel.fromJson(response);
    await _tokenStorage.saveSession(
      token: user.token,
      role: user.role,
      username: user.username,
      fullName: user.fullName,
      email: user.email,
    );
    return user;
  }

  Future<UserModel?> restoreSession() async {
    final cached = await _tokenStorage.readSession();
    if (cached == null) return null;
    return UserModel.fromStorage(cached);
  }

  Future<void> persistSession(UserModel user) {
    return _tokenStorage.saveSession(
      token: user.token,
      role: user.role,
      username: user.username,
      fullName: user.fullName,
      email: user.email,
    );
  }

  Future<void> logout() => _tokenStorage.clear();
}
