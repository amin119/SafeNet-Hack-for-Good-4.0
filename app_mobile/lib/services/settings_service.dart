import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  String name = 'Alex Maverick';
  String email = 'alex.maverick@email.com';

  bool inCarCamera = true;
  // store selected car color as a named value (e.g. 'red', 'white')
  String carColor = 'silver';
  bool hapticFeedback = true;
  bool locationSharing = true;

  // Theme preference: true = dark, false = light
  bool isDark = true;
  String locale = 'en';

  double volume = 0.5;
  int alertTypes = 5;

  SettingsService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    name = p.getString('name') ?? name;
    email = p.getString('email') ?? email;
    inCarCamera = p.getBool('inCarCamera') ?? inCarCamera;
  carColor = p.getString('carColor') ?? carColor;
    hapticFeedback = p.getBool('hapticFeedback') ?? hapticFeedback;
    locationSharing = p.getBool('locationSharing') ?? locationSharing;
    volume = p.getDouble('volume') ?? volume;
    alertTypes = p.getInt('alertTypes') ?? alertTypes;
    isDark = p.getBool('isDark') ?? isDark;
    locale = p.getString('locale') ?? locale;
    notifyListeners();
  }

  Future<void> _saveBool(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  Future<void> _saveDouble(String key, double value) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble(key, value);
  }

  Future<void> _saveInt(String key, int value) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(key, value);
  }

  Future<void> _saveString(String key, String value) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, value);
  }

  void setInCarCamera(bool v) {
    inCarCamera = v;
    _saveBool('inCarCamera', v);
    notifyListeners();
  }

  void setCarColor(String value) {
    carColor = value;
    _saveString('carColor', value);
    notifyListeners();
  }

  void setHapticFeedback(bool v) {
    hapticFeedback = v;
    _saveBool('hapticFeedback', v);
    notifyListeners();
  }

  void setLocationSharing(bool v) {
    locationSharing = v;
    _saveBool('locationSharing', v);
    notifyListeners();
  }

  void setIsDark(bool v) {
    isDark = v;
    _saveBool('isDark', v);
    notifyListeners();
  }

  void setName(String v) {
    name = v;
    _saveString('name', v);
    notifyListeners();
  }

  void setEmail(String v) {
    email = v;
    _saveString('email', v);
    notifyListeners();
  }

  void setLocale(String v) {
    locale = v;
    _saveString('locale', v);
    notifyListeners();
  }

  void setVolume(double v) {
    volume = v;
    _saveDouble('volume', v);
    notifyListeners();
  }

  void setAlertTypes(int v) {
    alertTypes = v;
    _saveInt('alertTypes', v);
    notifyListeners();
  }

  void logout() {
    // TODO: implement real logout
  }

  void deleteAccount() {
    // TODO: implement account deletion
  }
}