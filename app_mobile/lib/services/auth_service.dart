import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String apiBase = 'http://34.155.156.190:8000'; // Android emulator. Change for device/simulator.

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
        try {
          final body = jsonDecode(resp.body) as Map<String, dynamic>;
          accessToken = body['access_token'] as String?;
        } catch (_) {
          // backend may return a different shape; continue without token
          accessToken = null;
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_email', email);
        if (accessToken != null) await prefs.setString('access_token', accessToken!);
        userEmail = email;
        // fetch /me to get user id (only works if backend returned a token)
        await _fetchAndStoreProfile();
        isLoading = false;
        notifyListeners();
        return true;
      } else {
        // save server response as lastError to show to user
        try {
          lastError = resp.body;
        } catch (_) {
          lastError = 'Registration failed: ${resp.statusCode}';
        }
        isLoading = false;
        notifyListeners();
        return false;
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

  /// Upload an avatar image file to the backend and store the returned avatar_path in prefs.
  Future<bool> uploadAvatar(File file) async {
    if (accessToken == null) return false;
    try {
      final uri = Uri.parse('$apiBase/api/v1/users/me/avatar');
      final req = http.MultipartRequest('POST', uri);
      req.headers['Authorization'] = 'Bearer $accessToken';
      // attach file
      final multipartFile = await http.MultipartFile.fromPath('file', file.path);
      req.files.add(multipartFile);

      final streamed = await req.send();
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body) as Map<String, dynamic>;
        final prefs = await SharedPreferences.getInstance();
        if (body.containsKey('avatar_path')) {
          await prefs.setString('avatarPath', body['avatar_path'] ?? '');
        }
        // refresh local profile cache
        await _fetchAndStoreProfile();
        notifyListeners();
        return true;
      }
    } catch (e) {
      // ignore/return false on error
    }
    return false;
  }
}
