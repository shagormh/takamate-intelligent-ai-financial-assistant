import 'package:flutter/foundation.dart';
import 'api_service.dart';

class AuthStore extends ChangeNotifier {
  AuthStore._();
  static final AuthStore instance = AuthStore._();

  bool get isLoggedIn => ApiService.instance.token != null;
  Map<String, dynamic>? user;

  Future<void> load() async {
    await ApiService.instance.loadToken();
    if (ApiService.instance.token != null) {
      try {
        await fetchUser();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> fetchUser() async {
    final data = await ApiService.instance.get('/user') as Map<String, dynamic>;
    user = data;
    notifyListeners();
  }

  Future<void> updateUser({
    required String name,
    required String email,
    String? phone,
  }) async {
    final data =
        await ApiService.instance.put('/user', {
              'name': name,
              'email': email,
              'phone': phone,
            })
            as Map<String, dynamic>;
    user = data;
    notifyListeners();
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
  }) async {
    await ApiService.instance.put('/user/password', {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': password,
    });
  }

  Future<void> deleteAccount() async {
    await ApiService.instance.delete('/user');
    user = null;
    await ApiService.instance.setToken(null);
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data =
        await ApiService.instance.post('/register', {
              'name': name,
              'email': email,
              'password': password,
            })
            as Map<String, dynamic>;
    user = data['user'] as Map<String, dynamic>?;
    await ApiService.instance.setToken(data['token'] as String);
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final data =
        await ApiService.instance.post('/login', {
              'email': email,
              'password': password,
            })
            as Map<String, dynamic>;
    user = data['user'] as Map<String, dynamic>?;
    await ApiService.instance.setToken(data['token'] as String);
    notifyListeners();
  }

  Future<void> loginWithGoogle() async {
    // Google Sign-In needs platform setup (OAuth client ID / Firebase).
    // Backend endpoint is ready: POST /api/auth/google { id_token }
    throw Exception(
      'Google Sign-In setup baki: Google Cloud/Firebase OAuth config lagbe. Backend endpoint ready.',
    );
  }

  Future<void> logout() async {
    try {
      await ApiService.instance.post('/logout', {});
    } catch (_) {}
    user = null;
    await ApiService.instance.setToken(null);
    notifyListeners();
  }

  void notifyLoggedOut() {
    user = null;
    notifyListeners();
  }
}
