import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PermissionsService extends ChangeNotifier {
  bool location = false;
  bool camera = false;
  bool microphone = false;
  bool notifications = false;

  PermissionsService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    location = p.getBool('perm_location') ?? false;
    camera = p.getBool('perm_camera') ?? false;
    microphone = p.getBool('perm_microphone') ?? false;
    notifications = p.getBool('perm_notifications') ?? false;
    notifyListeners();
  }

  Future<void> _saveBool(String key, bool val) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, val);
  }

  Future<void> setLocation(bool v) async {
    location = v;
    await _saveBool('perm_location', v);
    notifyListeners();
  }

  Future<void> setCamera(bool v) async {
    camera = v;
    await _saveBool('perm_camera', v);
    notifyListeners();
  }

  Future<void> setMicrophone(bool v) async {
    microphone = v;
    await _saveBool('perm_microphone', v);
    notifyListeners();
  }

  Future<void> setNotifications(bool v) async {
    notifications = v;
    await _saveBool('perm_notifications', v);
    notifyListeners();
  }

  /// Mock method that 'requests' all permissions and persists true for each.
  Future<void> requestAll() async {
    // In a real app you'd call the platform permissions API.
    await setLocation(true);
    await setCamera(true);
    await setMicrophone(true);
    await setNotifications(true);
  }
}
