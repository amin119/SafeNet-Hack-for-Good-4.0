import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsService extends ChangeNotifier {
  bool location = false;
  bool camera = false;
  bool notifications = false;

  PermissionsService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    location = p.getBool('perm_location') ?? false;
  camera = p.getBool('perm_camera') ?? false;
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

    // Request notifications (supported platform-dependant)
    PermissionStatus notifStatus;
    try {
      notifStatus = await Permission.notification.request();
    } catch (e) {
      notifStatus = PermissionStatus.granted;
    }
    await setNotifications(notifStatus.isGranted);
  }

  /// Request only notifications permission (used when showing a focused popup)
  Future<void> requestNotifications() async {
    try {
      final status = await Permission.notification.request();
      await setNotifications(status.isGranted);
    } catch (_) {
      await setNotifications(true);
    }
  }

  Future<void> requestCamera() async {
    final status = await Permission.camera.request();
    await setCamera(status.isGranted);
  }

  Future<void> requestLocation() async {
    final status = await Permission.locationWhenInUse.request();
    await setLocation(status.isGranted);
  }
}
