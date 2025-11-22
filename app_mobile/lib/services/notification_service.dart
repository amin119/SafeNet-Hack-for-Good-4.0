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
  Future<void> showHighRiskAlert({required String title, required String body, Map<String, dynamic>? data}) async {
    final payload = json.encode({'type': data?['type'] ?? 'alert', ...?data});

    final androidDetails = AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.high, // Fixed: Importance.max is not a valid value for Importance enum
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(body),
      color: const Color(0xFFE53935),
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
      data: {'type': 'alert'},
    );
  }
}
