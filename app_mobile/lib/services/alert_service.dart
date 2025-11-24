import 'dart:convert';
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
  void addHistoryFromRelay(String raw) {
    String title = 'Relay Event';
    String subtitle = raw;
    String type = 'relay';
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        title = parsed['title']?.toString() ?? (parsed['type']?.toString() ?? title);
        subtitle = parsed['subtitle']?.toString() ?? parsed['message']?.toString() ?? parsed['body']?.toString() ?? subtitle;
        type = parsed['type']?.toString() ?? type;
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