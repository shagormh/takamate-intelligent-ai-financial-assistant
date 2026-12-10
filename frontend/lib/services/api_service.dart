import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  String? token;
  void Function()? onUnauthorized;

  // Override at build time for a real phone:
  // flutter build apk --release --dart-define=API_BASE_URL=http://<PC-LAN-IP>:8000/api
  // Web/desktop default: 127.0.0.1, Android emulator default: 10.0.2.2
  String get baseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) return defined;
    return kIsWeb ? 'http://127.0.0.1:8000/api' : 'http://10.0.2.2:8000/api';
  }

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('auth_token');
  }

  Future<void> setToken(String? value) async {
    token = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove('auth_token');
    } else {
      await prefs.setString('auth_token', value);
    }
  }

  static const _timeout = Duration(seconds: 10);

  Future<dynamic> get(String path) async {
    final res = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(_timeout);
    return _handle(res);
  }

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    Duration? timeout,
  }) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(timeout ?? _timeout);
    return _handle(res);
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final res = await http
        .put(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _handle(res);
  }

  Future<dynamic> delete(String path) async {
    final res = await http
        .delete(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(_timeout);
    return _handle(res);
  }

  Map<String, String> _headers() => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<dynamic> _handle(http.Response res) async {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }
    if (res.statusCode == 401) {
      // Token invalid/expired.
      await setToken(null);
      onUnauthorized?.call();
      throw Exception('Unauthenticated. Please login again.');
    }
    throw Exception('API ${res.statusCode}: ${res.body}');
  }
}
