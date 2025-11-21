import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class AuthService extends ChangeNotifier {
  bool isLoading = false;
  String? userEmail;
  String? userId;

  AuthService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    userEmail = p.getString('user_email');
    userId = p.getString('user_id');
    notifyListeners();
  }

  /// Simple registration flow: validates externally and persists a mock user.
  /// Returns true on success.
  Future<bool> register({required String email, required String password}) async {
    isLoading = true;
    notifyListeners();

    // simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    // create a simple user id and persist email/id locally
    final id = const Uuid().v4();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_email', email);
    await prefs.setString('user_id', id);

    userEmail = email;
    userId = id;

    isLoading = false;
    notifyListeners();
    return true;
  }

  /// Simple sign-in that persists the email and user id locally. Returns true on success.
  Future<bool> signIn({required String email, required String password}) async {
    isLoading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 600));
    final prefs = await SharedPreferences.getInstance();
    // if a user id doesn't exist yet, create one
    final id = prefs.getString('user_id') ?? const Uuid().v4();
    await prefs.setString('user_email', email);
    await prefs.setString('user_id', id);
    userEmail = email;
    userId = id;
    isLoading = false;
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_email');
    await prefs.remove('user_id');
    userEmail = null;
    userId = null;
    notifyListeners();
  }
}
