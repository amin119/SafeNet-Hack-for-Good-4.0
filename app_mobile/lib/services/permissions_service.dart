import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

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
  /// Request platform permissions for location/camera/microphone/notifications.
  /// Falls back to saving the user's choices as persisted flags.
  Future<void> requestAll() async {
    // Request location
    final locStatus = await Permission.locationWhenInUse.request();
    await setLocation(locStatus.isGranted);

    // Request camera
    final camStatus = await Permission.camera.request();
    await setCamera(camStatus.isGranted);

    // Request microphone
    final micStatus = await Permission.microphone.request();
    await setMicrophone(micStatus.isGranted);

    // Request notifications (supported platform-dependant)
    PermissionStatus notifStatus;
    try {
      notifStatus = await Permission.notification.request();
    } catch (e) {
      // Some platforms don't support notification permission via permission_handler; treat as granted if app-level notifications allowed
      notifStatus = PermissionStatus.granted;
    }
    await setNotifications(notifStatus.isGranted);
  }
}
