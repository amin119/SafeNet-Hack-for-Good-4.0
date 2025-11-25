import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/alert_item.dart';
import 'package:uuid/uuid.dart';
import 'notification_service.dart';

class AlertService extends ChangeNotifier {
  AlertService._internal() {
    // sample active alert
    _activeAlerts.add(AlertItem(
      id: Uuid().v4(),
      title: 'Accident Ahead',
      subtitle: 'US-101 S, near exit 399A',
      distance: '500m',
      timestamp: DateTime.now(),
      type: 'accident',
    ));
  }
  static final AlertService instance = AlertService._internal();

  final List<AlertItem> _activeAlerts = [];
  final List<AlertItem> _history = [];
  bool _isDriving = false;

  List<AlertItem> get activeAlerts => List.unmodifiable(_activeAlerts);
  List<AlertItem> get history => List.unmodifiable(_history);
  bool get isDriving => _isDriving;

  void dismissAlert(AlertItem a) {
    _activeAlerts.removeWhere((e) => e.id == a.id);
    // add to history with dismissal timestamp
    _history.insert(0, a.copyWith(timestamp: DateTime.now()));
    notifyListeners();
  }

  void addAlert(AlertItem a) {
    _activeAlerts.insert(0, a);
    notifyListeners();
    // Fire a local notification for critical alerts if notification service is ready
    try {
      if (NotificationService().isInitialized) {
        if (a.type == 'accident') {
          // parse distance if possible (e.g. '500m')
          final digits = RegExp(r"(\d+)").firstMatch(a.distance);
          final meters = digits != null ? int.tryParse(digits.group(0) ?? '500') ?? 500 : 500;
          NotificationService().showAccidentAheadAlert(meters: meters);
        } else {
          NotificationService().showHighRiskAlert(title: a.title, body: a.subtitle, data: {'type': a.type});
        }
      }
    } catch (_) {
      // ignore notification failures; app should still function
    }
  }

  void setDriving(bool v) {
    _isDriving = v;
    notifyListeners();
  }

  void clearHistory() {
    _history.clear();
    notifyListeners();
  }

  /// Add a history entry that originates from the relay websocket.
  /// The `raw` value may be plain text or a JSON object with fields
  /// like `title`, `subtitle`, `message`, and `type`.
  void addHistoryFromRelay(String raw, {double? userLat, double? userLon}) {
    String title = 'Relay Event';
    String subtitle = raw;
    String type = 'relay';

    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        // Delegate to central formatter so history entries match notifications and UI
        final formatted = formatRelayPayload(parsed, userLat: userLat, userLon: userLon);
        title = formatted['title'] as String? ?? title;
        subtitle = formatted['subtitle'] as String? ?? subtitle;
        type = formatted['type'] as String? ?? type;
      }
    } catch (_) {
      // not JSON, keep raw as subtitle
    }

    final item = AlertItem(
      id: Uuid().v4(),
      title: title,
      subtitle: subtitle,
      distance: '',
      timestamp: DateTime.now(),
      type: type,
    );
    _history.insert(0, item);
    notifyListeners();
  }

  /// Format a parsed relay event (Map) into a consistent set of fields used
  /// by notifications, history entries and in-app alerts.
  /// Returns a map with: title, subtitle, type, meters (double?), distanceText
  /// Format a parsed relay event. Optionally provide `userLat`/`userLon` to
  /// compute distance from the device GPS; otherwise the formatter will use
  /// broker-provided user coordinates (if present) or a safe emulator fallback.
  Map<String, dynamic> formatRelayPayload(Map parsed, {double? userLat, double? userLon}) {
    final category = parsed['category']?.toString() ?? '';
    final sub = parsed['sub_category']?.toString() ?? parsed['subCategory']?.toString() ?? '';
    final make = parsed['car_make']?.toString() ?? '';
    final model = parsed['car_model']?.toString() ?? '';
    final color = parsed['car_color']?.toString() ?? '';
    final latRaw = parsed['latitude']?.toString() ?? '';
    final lonRaw = parsed['longitude']?.toString() ?? '';

    String capitalize(String s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
    final title = '${sub.isNotEmpty ? capitalize(sub) : (category.isNotEmpty ? capitalize(category) : 'Relay Event')} detected';

    final medList = <String>[];
    if (parsed['medical_diabetes'] == true) medList.add('diabetes');
    if (parsed['medical_severe_allergies'] == true) medList.add('severe allergies');
    if (parsed['medical_epilepsy'] == true) medList.add('epilepsy');
    if ((parsed['medical_other'] ?? '').toString().isNotEmpty) medList.add(parsed['medical_other'].toString());
    final medSummary = medList.isNotEmpty ? medList.join(', ') : 'none';

    final vehicle = ((make + ' ' + model).trim()).isNotEmpty ? (make + ' ' + model).trim() : 'Vehicle';
    final colorPart = color.isNotEmpty ? ' ($color)' : '';

    // Determine distance using (preference):
    // 1) provided userLat/userLon (device GPS),
    // 2) broker-provided user_latitude/user_longitude,
    // 3) hard-coded fallback for emulator testing.
    double? meters;
    try {
      double uLat = userLat ?? double.tryParse(parsed['user_latitude']?.toString() ?? parsed['your_latitude']?.toString() ?? '') ?? 34.0600;
      double uLon = userLon ?? double.tryParse(parsed['user_longitude']?.toString() ?? parsed['your_longitude']?.toString() ?? '') ?? -118.2500;
      final eventLat = double.tryParse(latRaw);
      final eventLon = double.tryParse(lonRaw);
      if (eventLat != null && eventLon != null) {
        meters = _haversineMeters(uLat, uLon, eventLat, eventLon);
      }
    } catch (_) {
      meters = null;
    }

    String formatDistance(double? m) {
      if (m == null) return 'unknown distance';
      if (m < 1000) return '${m.toInt()} m';
      return '${(m / 1000).toStringAsFixed(1)} km';
    }

    final distanceText = formatDistance(meters);

    final emergencyName = parsed['emergency_contact_name']?.toString() ?? '';
    final emergencyNumber = parsed['emergency_number']?.toString() ?? '';

    final parts = <String>[];
    parts.add('$vehicle$colorPart — $distanceText away');
    if (emergencyName.isNotEmpty || emergencyNumber.isNotEmpty) parts.add('Emergency: ${emergencyName.isNotEmpty ? emergencyName : ''}${emergencyNumber.isNotEmpty ? ' (' + emergencyNumber + ')' : ''}');
    parts.add('Medical: $medSummary');
    final baseSubtitle = parts.join('\n');

    final type = sub.isNotEmpty ? sub : (category.isNotEmpty ? category : 'relay');

    // Determine source label: prefer explicit device coords passed in, then
    // broker-provided user coords, otherwise fallback.
    String source;
    if (userLat != null && userLon != null) {
      source = 'device';
    } else if ((parsed['user_latitude'] ?? parsed['your_latitude']) != null) {
      source = 'broker';
    } else {
      source = 'fallback';
    }

    final subtitle = '$baseSubtitle\nSource: $source';

    return {
      'title': title,
      'subtitle': subtitle,
      'type': type,
      'meters': meters,
      'distanceText': distanceText,
      'source': source,
    };
  }
  // Simple Haversine implementation to compute meters between two lat/lon pairs
  double _haversineMeters(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371000.0;
    final dLat = (lat2 - lat1) * (3.141592653589793 / 180.0);
    final dLon = (lon2 - lon1) * (3.141592653589793 / 180.0);
    final rLat1 = lat1 * (3.141592653589793 / 180.0);
    final rLat2 = lat2 * (3.141592653589793 / 180.0);
    final a = (sin(dLat / 2) * sin(dLat / 2)) + (cos(rLat1) * cos(rLat2) * sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  // helper to generate alerts (could be used by testing)
  AlertItem createAlert({
    required String title,
    required String subtitle,
    String distance = '',
    String type = 'generic',
  }) {
    return AlertItem(
      id: Uuid().v4(),
      title: title,
      subtitle: subtitle,
      distance: distance,
      timestamp: DateTime.now(),
      type: type,
    );
  }
}