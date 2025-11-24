import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  String name = 'Alex Maverick';
  String email = 'alex.maverick@email.com';

  bool inCarCamera = true;
  // store selected car color as a named value (e.g. 'red', 'white')
  String carColor = 'silver';
  // persisted car make/model
  String carMake = '';
  String carModel = '';
  // license plate (stored encrypted elsewhere)
  String licensePlate = '';
  bool hapticFeedback = true;
  bool locationSharing = true;
  // Emergency contact number (user provided)
  String emergencyNumber = '';
  // Emergency contact person name
  String emergencyContactName = '';
  // Medical condition flags (loaded from preferences)
  bool medicalDiabetes = false;
  bool medicalSevereAllergies = false;
  bool medicalEpilepsy = false;
  String medicalOther = '';
  // Avatar path returned by backend after upload
  String avatarPath = '';

  // Theme preference: true = dark, false = light
  bool isDark = true;
  String locale = 'en';
  // Birth date saved from profile setup (ISO-8601 string in prefs)
  DateTime? birthDate;

  double volume = 0.5;
  int alertTypes = 5;

  SettingsService();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    name = p.getString('name') ?? name;
    email = p.getString('email') ?? email;
    inCarCamera = p.getBool('inCarCamera') ?? inCarCamera;
  carColor = p.getString('carColor') ?? carColor;
  carMake = p.getString('carMake') ?? carMake;
  carModel = p.getString('carModel') ?? carModel;
    hapticFeedback = p.getBool('hapticFeedback') ?? hapticFeedback;
    locationSharing = p.getBool('locationSharing') ?? locationSharing;
    volume = p.getDouble('volume') ?? volume;
    alertTypes = p.getInt('alertTypes') ?? alertTypes;
    isDark = p.getBool('isDark') ?? isDark;
  locale = p.getString('locale') ?? locale;
  final bd = p.getString('birthDate');
  birthDate = bd == null ? null : DateTime.tryParse(bd);
    emergencyNumber = p.getString('emergencyNumber') ?? emergencyNumber;
    emergencyContactName = p.getString('emergencyContactName') ?? emergencyContactName;
    // medical flags and free-text
    medicalDiabetes = p.getBool('medical_diabetes') ?? false;
    medicalSevereAllergies = p.getBool('medical_severeAllergies') ?? false;
    medicalEpilepsy = p.getBool('medical_epilepsy') ?? false;
    medicalOther = p.getString('medical_other') ?? '';
    licensePlate = p.getString('licensePlate') ?? licensePlate;
    avatarPath = p.getString('avatarPath') ?? avatarPath;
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

  // Profile-related setters
  void setLicensePlate(String v) {
    licensePlate = v;
    _saveString('licensePlate', v);
    notifyListeners();
  }

  void setCarMake(String v) {
    carMake = v;
    _saveString('carMake', v);
    notifyListeners();
  }

  void setCarModel(String v) {
    carModel = v;
    _saveString('carModel', v);
    notifyListeners();
  }

  void setEmergencyNumber(String v) {
    emergencyNumber = v;
    _saveString('emergencyNumber', v);
    notifyListeners();
  }

  void setEmergencyContactName(String v) {
    emergencyContactName = v;
    _saveString('emergencyContactName', v);
    notifyListeners();
  }

  /// Persist the user's avatar path returned by the backend. Passing an empty string clears it.
  Future<void> setAvatarPath(String v) async {
    avatarPath = v;
    final p = await SharedPreferences.getInstance();
    if (v.isEmpty) {
      await p.remove('avatarPath');
    } else {
      await p.setString('avatarPath', v);
    }
    notifyListeners();
  }

  /// Persist the user's birth date. Passing `null` clears the stored value.
  Future<void> setBirthDate(DateTime? v) async {
    birthDate = v;
    final p = await SharedPreferences.getInstance();
    if (v == null) {
      await p.remove('birthDate');
    } else {
      await p.setString('birthDate', v.toIso8601String());
    }
    notifyListeners();
  }

  void setMedicalConditions({bool? diabetes, bool? severeAllergies, bool? epilepsy, String? other}) {
    if (diabetes != null) {
      medicalDiabetes = diabetes;
      _saveBool('medical_diabetes', diabetes);
    }
    if (severeAllergies != null) {
      medicalSevereAllergies = severeAllergies;
      _saveBool('medical_severeAllergies', severeAllergies);
    }
    if (epilepsy != null) {
      medicalEpilepsy = epilepsy;
      _saveBool('medical_epilepsy', epilepsy);
    }
    if (other != null) {
      medicalOther = other;
      _saveString('medical_other', other);
    }
    notifyListeners();
  }

  void setShareCrashData(bool v) {
    _saveBool('shareCrashData', v);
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