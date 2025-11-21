import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String apiBase = 'http://10.0.2.2:8000'; // Android emulator. Change for device/simulator.

class AuthService extends ChangeNotifier {
  bool isLoading = false;
  String? userEmail;
  String? userId;
  String? accessToken;
  String? lastError;

  AuthService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    userEmail = p.getString('user_email');
    userId = p.getString('user_id');
    accessToken = p.getString('access_token');
    notifyListeners();
  }

  /// Register against the backend /users/signup endpoint. Returns true on success.
  Future<bool> register({required String email, required String password, required String confirmPassword}) async {
    isLoading = true;
    notifyListeners();
    try {
  final url = Uri.parse('$apiBase/api/v1/users/signup');
      final resp = await http.post(url,
          headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email, 'password': password, 'confirm_password': confirmPassword}));
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        accessToken = body['access_token'] as String?;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', email);
        if (accessToken != null) await prefs.setString('access_token', accessToken!);
        userEmail = email;
        // fetch /me to get user id
        await _fetchAndStoreProfile();
        isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (_) {}
    isLoading = false;
    notifyListeners();
    return false;
  }

  /// Sign in using the backend /users/login endpoint. Returns true on success.
  Future<bool> signIn({required String email, required String password}) async {
    isLoading = true;
    notifyListeners();
    try {
      final url = Uri.parse('$apiBase/api/v1/users/login');
      final resp = await http.post(url,
          headers: {'Content-Type': 'application/json'}, body: jsonEncode({'email': email, 'password': password}));
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        accessToken = body['access_token'] as String?;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', email);
        if (accessToken != null) await prefs.setString('access_token', accessToken!);
        userEmail = email;
        // fetch profile to obtain user id
        await _fetchAndStoreProfile();
        isLoading = false;
        lastError = null;
        notifyListeners();
        return true;
      } else {
        // save the response body as lastError when available
        try {
          lastError = resp.body;
        } catch (e) {
          lastError = 'Unexpected server response: ${resp.statusCode}';
        }
      }
    } catch (e) {
      lastError = e.toString();
    }
    isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> _fetchAndStoreProfile() async {
    if (accessToken == null) return;
    try {
  final url = Uri.parse('$apiBase/api/v1/users/me');
      final resp = await http.get(url, headers: {'Authorization': 'Bearer $accessToken'});
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        final prefs = await SharedPreferences.getInstance();
        if (body.containsKey('id')) {
          userId = body['id'].toString();
          await prefs.setString('user_id', userId!);
        }
        if (body.containsKey('email')) {
          userEmail = body['email'] as String?;
          await prefs.setString('user_email', userEmail ?? '');
        }
      }
    } catch (_) {}
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_email');
    await prefs.remove('user_id');
    await prefs.remove('access_token');
    userEmail = null;
    userId = null;
    accessToken = null;
    notifyListeners();
  }
}
