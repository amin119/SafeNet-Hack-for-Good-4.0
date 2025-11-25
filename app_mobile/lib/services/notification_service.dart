import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Simple singleton service to show local notifications and handle taps.
class NotificationService {
  NotificationService._privateConstructor();
  static final NotificationService _instance = NotificationService._privateConstructor();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  late final AndroidNotificationChannel _channel;
  GlobalKey<NavigatorState>? navigatorKey;
  bool isInitialized = false;

  // Static callback for background notification handling
  @pragma('vm:entry-point')
  static void notificationTapBackground(NotificationResponse response) {
    // handle background tap
  }

  Future<void> init(GlobalKey<NavigatorState>? navKey) async {
    navigatorKey = navKey;

    _channel = const AndroidNotificationChannel(
      'safenet_alerts', // id
      'SafeNet Alerts', // title
      description: 'High priority alerts from SafeNet',
      importance: Importance.high,
    );

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handleNotificationTap(response.payload);
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    // Create Android channel
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  isInitialized = true;
  }

  void _handleNotificationTap(String? payload) {
    if (payload == null) return;
    try {
      final map = json.decode(payload) as Map<String, dynamic>;
      final type = map['type'] as String?;
      if (type == 'alert') {
        // Example: navigate to alerts screen or a report
        navigatorKey?.currentState?.pushNamed('/alerts');
      } else if (type == 'report' && map['period'] != null) {
        navigatorKey?.currentState?.pushNamed('/reports', arguments: {'period': map['period']});
      }
    } catch (_) {
      // fallback: open alerts
      navigatorKey?.currentState?.pushNamed('/alerts');
    }
  }

  /// Show a high-priority alert notification (immediate).
  ///
  /// `data` may contain a `type` key (one of: drowsiness, distraction, accident, emotions, driving, environment)
  /// which determines the icon/color used on Android. Fallback icon/resource is the app launcher icon.
  Future<void> showHighRiskAlert({required String title, required String body, Map<String, dynamic>? data}) async {
    final payload = json.encode({'type': data?['type'] ?? 'alert', ...?data});

    // Mapping of event subcategories to a color and (optional) Android icon resource name.
    // Icon resource should be added to Android mipmap/drawable if you want distinct icons.
  const Map<String, Map<String, dynamic>> styleMap = {
      'drowsiness': {'color': Color(0xFFFFA000), 'icon': '@mipmap/ic_launcher'},
      'distraction': {'color': Color(0xFFFF7043), 'icon': '@mipmap/ic_launcher'},
      'accident': {'color': Color(0xFFD32F2F), 'icon': '@mipmap/ic_launcher'},
      'emotions': {'color': Color(0xFF7B1FA2), 'icon': '@mipmap/ic_launcher'},
      'driving': {'color': Color(0xFF1976D2), 'icon': '@mipmap/ic_launcher'},
      'environment': {'color': Color(0xFF388E3C), 'icon': '@mipmap/ic_launcher'},
    };

    final type = (data?['type'] ?? 'alert').toString();
  final style = styleMap[type] ?? {'color': const Color(0xFFE53935), 'icon': '@mipmap/ic_launcher'};
    final Color color = style['color'] as Color;
    final String icon = style['icon'] as String;

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
      color: color,
      icon: icon,
      // set additional options as needed
    );
    const iosDetails = DarwinNotificationDetails();

    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _plugin.show(
      0,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Convenience wrapper for the sample screenshot-like alert
  Future<void> showAccidentAheadAlert({required int meters}) async {
    await showHighRiskAlert(
      title: 'HIGH-RISK ALERT',
      body: 'Accident reported ${meters}m ahead. Proceed with caution.',
      data: {'type': 'accident', 'distance_meters': meters},
    );
  }
}
