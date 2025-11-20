import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlertSettingsService extends ChangeNotifier {
  bool drowsyDriver = true;
  bool aggressiveAcceleration = true;
  bool hardBraking = true;
  bool collisionWarning = true;

  double alertVolume = 0.8;
  bool vibration = true;

  AlertSettingsService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    drowsyDriver = p.getBool('alert_drowsy') ?? drowsyDriver;
    aggressiveAcceleration = p.getBool('alert_aggressive') ?? aggressiveAcceleration;
    hardBraking = p.getBool('alert_hardbrake') ?? hardBraking;
    collisionWarning = p.getBool('alert_collision') ?? collisionWarning;
    alertVolume = p.getDouble('alert_volume') ?? alertVolume;
    vibration = p.getBool('alert_vibration') ?? vibration;
    notifyListeners();
  }

  Future<void> _saveBool(String key, bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, v);
  }

  Future<void> _saveDouble(String key, double v) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(key, v);
  }

  Future<void> setDrowsy(bool v) async {
    drowsyDriver = v;
    await _saveBool('alert_drowsy', v);
    notifyListeners();
  }

  Future<void> setAggressive(bool v) async {
    aggressiveAcceleration = v;
    await _saveBool('alert_aggressive', v);
    notifyListeners();
  }

  Future<void> setHardBraking(bool v) async {
    hardBraking = v;
    await _saveBool('alert_hardbrake', v);
    notifyListeners();
  }

  Future<void> setCollision(bool v) async {
    collisionWarning = v;
    await _saveBool('alert_collision', v);
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    alertVolume = v;
    await _saveDouble('alert_volume', v);
    notifyListeners();
  }

  Future<void> setVibration(bool v) async {
    vibration = v;
    await _saveBool('alert_vibration', v);
    notifyListeners();
  }
}
