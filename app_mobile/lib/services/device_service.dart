import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DeviceType { camera, smartwatch }

class DiscoveredDevice {
  final String id;
  final String name;
  final DeviceType type;
  bool connected;

  DiscoveredDevice({required this.id, required this.name, required this.type, this.connected = false});
}

class DeviceService extends ChangeNotifier {
  bool scanning = false;
  List<DiscoveredDevice> devices = [];
  String? connectedDeviceId;

  DeviceService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    connectedDeviceId = p.getString('connected_device_id');
    notifyListeners();
  }

  Future<void> _saveConnected(String? id) async {
    final p = await SharedPreferences.getInstance();
    if (id == null) {
      await p.remove('connected_device_id');
    } else {
      await p.setString('connected_device_id', id);
    }
  }

  /// Start a simulated scan. This will populate `devices` with a fake camera after a short delay.
  Future<void> startScan({DeviceType type = DeviceType.camera}) async {
    scanning = true;
    devices = [];
    notifyListeners();

    // simulate discovery events
    await Future.delayed(const Duration(milliseconds: 700));
    devices.add(DiscoveredDevice(id: 'dev-001', name: type == DeviceType.camera ? 'SafeCam A1' : 'SafeWatch X', type: type));
    notifyListeners();

    // optionally discover another device
    await Future.delayed(const Duration(milliseconds: 900));
    devices.add(DiscoveredDevice(id: 'dev-002', name: type == DeviceType.camera ? 'SafeCam B2' : 'SafeWatch Y', type: type));
    notifyListeners();

    scanning = false;
    notifyListeners();
  }

  Future<void> stopScan() async {
    scanning = false;
    notifyListeners();
  }

  Future<void> connect(String id) async {
    for (final d in devices) {
      d.connected = d.id == id;
    }
    connectedDeviceId = id;
    await _saveConnected(id);
    notifyListeners();
  }

  Future<void> disconnect() async {
    for (final d in devices) {
      d.connected = false;
    }
    connectedDeviceId = null;
    await _saveConnected(null);
    notifyListeners();
  }
}
