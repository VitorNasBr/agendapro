import '../core/api_client.dart';
import '../core/auth_storage.dart';
import '../models/user.dart';

class AuthService {
  AuthService(this._api);

  final ApiClient _api;

  Future<Session> login(String email, String password) async {
    final data = await _api.post('/auth/login', {'email': email.trim(), 'password': password});
    return _session(data);
  }

  Future<Session> register({
    required UserRole role,
    required String name,
    required String email,
    required String phone,
    required String password,
    String? profession,
  }) async {
    final data = await _api.post('/auth/register', {
      'role': roleToApi(role),
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone,
      'password': password,
      if (role == UserRole.professional && profession != null && profession.trim().isNotEmpty)
        'profession': profession.trim(),
    });
    return _session(data);
  }

  Future<AppUser> me() async => AppUser.fromJson(await _api.get('/me') as Map<String, dynamic>);

  Future<AppUser> updateMe(Map<String, dynamic> changes) async =>
      AppUser.fromJson(await _api.put('/me', changes) as Map<String, dynamic>);

  Session _session(dynamic data) {
    final map = data as Map<String, dynamic>;
    return Session(token: map['token'] as String, user: AppUser.fromJson(map['user'] as Map<String, dynamic>));
  }
}
