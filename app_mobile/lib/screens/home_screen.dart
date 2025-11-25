import 'dart:ui';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
// math utilities not required here; distance computation is centralized in AlertService
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/alert_service.dart';
import '../models/alert_item.dart';
import 'package:provider/provider.dart';
import '../services/localization.dart';
import '../services/permissions_service.dart';
import '../services/auth_service.dart';
import '../services/background_camera_service.dart';
import '../services/device_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/notification_service.dart';
import '../services/location_service.dart';
// Distance computation uses `LocationService` (device GPS) when available.
import '../widgets/bottom_nav_bar.dart';
import '../widgets/wave_ripple.dart';
// Navigation uses named routes from main.dart; keep imports minimal

// Distance computation is centralized in AlertService.formatRelayPayload for
// consistent behavior across notifications, UI and history.

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final svc = AlertService.instance;
  final BackgroundCameraService _bgCam = BackgroundCameraService();
  // wave animation moved to reusable WaveRipple widget
  bool _startAnimating = false;
  WebSocket? _relaySocket;
  bool _relayConnected = false;
  final List<String> _relayLogs = [];
  final List<String> _relayMessages = [];

  @override
  void initState() {
    super.initState();
    svc.addListener(_onChange);
  }

  void _onChange() {
    setState(() {});
  }

  @override
  void dispose() {
    svc.removeListener(_onChange);
    super.dispose();
  }



  void _dismiss(AlertItem a) {
    svc.dismissAlert(a);
    // optionally show snackbar
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${a.title} dismissed')));
  }

  Widget _activeAlertCard(AlertItem a) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
      child: Builder(
        builder: (context) {
          final style = NotificationService.styleMap[a.type] ?? {'color': Theme.of(context).primaryColor, 'icon': '@mipmap/ic_launcher'};
          final Color bg = style['color'] as Color? ?? Theme.of(context).primaryColor;
          // Use a subtle card background with a colored sidebar to indicate type
          return Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
              child: Row(
                children: [
                  // colored sidebar
                  Container(width: 8, height: 80, decoration: BoxDecoration(color: bg, borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12))),),
                  const SizedBox(width: 12),
                  Icon(Icons.car_crash, color: Theme.of(context).colorScheme.onSurface, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          // show the same multi-line subtitle used for notifications and history
                          Text(a.subtitle, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191)), maxLines: 4, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: ElevatedButton(
                      onPressed: () => _dismiss(a),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).cardColor.withAlpha(31),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        elevation: 0,
                      ),
                      child: Text(t(context, 'dismiss'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface)),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _noAlertsCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30),
  decoration: BoxDecoration(color: Theme.of(context).cardColor.withAlpha(20), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Icon(Icons.notifications_off, color: Theme.of(context).colorScheme.onSurface.withAlpha(140), size: 44),
            const SizedBox(height: 12),
            Text(t(context, 'no_alerts_nearby'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(t(context, 'you_will_be_notified'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(140))),
          ],
        ),
      ),
    );
  }

  Widget _waves() {
    return WaveRipple(animate: _startAnimating || svc.isDriving);
  }

  @override
  Widget build(BuildContext context) {
  final active = svc.activeAlerts;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: Drawer(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(child: Text('SafeNet', style: GoogleFonts.inter(fontSize: 22, color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700))),
            ListTile(
              leading: Icon(Icons.person, color: Theme.of(context).colorScheme.onSurface),
              title: Text(t(context, 'profile'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/profile');
              },
            ),
            ListTile(
              leading: Icon(Icons.bluetooth, color: Theme.of(context).colorScheme.onSurface),
              title: Text(t(context, 'connect_device'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/connect');
              },
            ),
            ListTile(
              leading: Icon(Icons.history, color: Theme.of(context).colorScheme.onSurface),
              title: Text(t(context, 'history'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/history');
              },
            ),
            ListTile(
              leading: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface),
              title: Text(t(context, 'settings'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/settings');
              },
            ),
            // Reports are accessible under Explore / Bottom Nav; removed from drawer to avoid duplication
          ],
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14),
                  child: Row(
                    children: [
                      Builder(
                        builder: (ctx) => GestureDetector(
                          onTap: () => Scaffold.of(ctx).openDrawer(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: Theme.of(context).cardColor.withAlpha(15), shape: BoxShape.circle),
                            child: Icon(Icons.menu, color: Theme.of(context).colorScheme.onSurface),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('SafeNet', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      const Spacer(),
                      Row(
                        children: [
                          _topCircleIcon(Icons.wifi_tethering, Theme.of(context).primaryColor),
                          const SizedBox(width: 8),
                          _topCircleIcon(Icons.gps_fixed, Theme.of(context).primaryColor),
                        ],
                      )
                    ],
                  ),
                ),

                // active alert or nothing
                if (active.isNotEmpty) _activeAlertCard(active.first) else _noAlertsCard(),

                const SizedBox(height: 12),
                const SizedBox(height: 12),

                // driving CTA
                Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_startAnimating || svc.isDriving) _waves(),
                        GestureDetector(
                          onTap: () async {
                            print('Starting local wave animation while requesting native OS permissions');

                            // start local wave animation while requesting native OS permissions
                            setState(() => _startAnimating = true);
                
                            final perms = context.read<PermissionsService>();
                            // request native camera & precise location dialogs
                            await perms.requestCamera();
                            await perms.requestLocation();

                            if (!mounted) return;
                            // if either required permission is missing, stop animating and inform the user
                            if (!perms.camera || !perms.location) {
                              setState(() => _startAnimating = false);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'camera_location_required'))));
                              return;
                            }

                            // permissions granted — ensure user is authenticated
                            final auth = context.read<AuthService>();
                            if (auth.accessToken == null) {
                              // No token: stop animation and send user to login screen
                              setState(() => _startAnimating = false);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'please_login_to_continue'))));
                              Navigator.of(context).pushNamed('/login');
                              return;
                            }

                            // permissions granted — toggle driving state (WaveRipple will continue because svc.isDriving is true)
                            svc.setDriving(!svc.isDriving);
                            // connect/disconnect to local relay websocket depending on new driving state
                            try {
                              if (svc.isDriving) {
                                await _connectRelaySocket();
                                // start camera in background (no UI navigation)
                                print('[HOME] Starting background camera service');
                                try {
                                  await _bgCam.init(autoStart: true);
                                } catch (e) {
                                  print('[HOME] Failed to start background camera: $e');
                                }
                              } else {
                                await _disconnectRelaySocket();
                                print('[HOME] Stopping background camera service');
                                try {
                                  await _bgCam.stop();
                                } catch (e) {
                                  print('[HOME] Failed to stop background camera: $e');
                                }
                              }
                            } catch (e) {
                              print('[RELAY] Socket lifecycle error: $e');
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Relay socket error: $e')));
                            }
                            setState(() => _startAnimating = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(svc.isDriving ? t(context, 'monitoring_started') : t(context, 'monitoring_stopped'))));
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 600),
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: _relayConnected ? Colors.green : Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: (_relayConnected ? Colors.green : Theme.of(context).primaryColor).withAlpha(51), blurRadius: 30, offset: const Offset(0, 12)),
                                BoxShadow(color: (_relayConnected ? Colors.green : Theme.of(context).primaryColor).withAlpha(60), blurRadius: svc.isDriving ? 26 : 6, spreadRadius: svc.isDriving ? 2 : 0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(t(context, 'start_driving'), style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Text(
                        t(context, 'press_activate_camera'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),

                const SizedBox(height: 16),
              ],
            ),

            // bottom red floating action already handled with BottomAppBar / FAB
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (i) {
          switch (i) {
            case 1:
              Navigator.of(context).pushNamed('/history');
              break;
            case 2:
              Navigator.of(context).pushNamed('/reports_list');
              break;
            case 3:
              Navigator.of(context).pushNamed('/emergency');
              break;
            default:
              // Dashboard: stay on this screen
              break;
          }
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        onPressed: () async {
          // Report accident: request location, POST to backend, and add local alert
          final messenger = ScaffoldMessenger.of(context);

          // Ensure we have permission and ask user if needed
          final perms = context.read<PermissionsService>();
          await perms.requestLocation();
          if (!perms.location) {
            messenger.showSnackBar(SnackBar(content: Text(t(context, 'location_permission_required'))));
            return;
          }

          try {
            // Ensure Geolocator permission state is OK
            LocationPermission gp = await Geolocator.checkPermission();
            if (gp == LocationPermission.denied) gp = await Geolocator.requestPermission();
            if (gp == LocationPermission.denied || gp == LocationPermission.deniedForever) {
              messenger.showSnackBar(SnackBar(content: Text(t(context, 'location_permission_required'))));
              return;
            }

            final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
            final lat = pos.latitude;
            final lon = pos.longitude;

            // Compose request to backend
            final deviceSvc = context.read<DeviceService>();
            final auth = context.read<AuthService>();
            final deviceId = deviceSvc.connectedDeviceId ?? auth.userId ?? 'mobile-unknown';

            final uri = Uri.parse('$apiBase/api/v1/events');
            final payload = jsonEncode({
              'category': 'environment',
              'sub_category': 'accident',
              'device_id': deviceId,
              'latitude': lat,
              'longitude': lon,
              'timestamp': DateTime.now().toUtc().toIso8601String()
            });

            final resp = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: payload);
            if (resp.statusCode == 200 || resp.statusCode == 201) {
              messenger.showSnackBar(SnackBar(content: Text(t(context, 'report_sent'))));
              final newAlert = svc.createAlert(title: 'Accident reported at ${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)}', subtitle: '', type: 'accident', distance: '');
              svc.addAlert(newAlert);
            } else {
              messenger.showSnackBar(SnackBar(content: Text('Failed to send report: ${resp.statusCode}')));
            }
          } catch (e) {
            messenger.showSnackBar(SnackBar(content: Text('Report error: $e')));
          }
        },
        child: Icon(Icons.add_alert, color: Theme.of(context).colorScheme.onPrimary),
      ),
    );
  }

  // Nav items are now provided by the shared BottomNavBar widget.

  static Widget _topCircleIcon(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
  decoration: BoxDecoration(color: color.withAlpha(31), shape: BoxShape.circle),
      child: Icon(icon, color: color),
    );
  }

  Future<void> _connectRelaySocket() async {
    if (_relaySocket != null) return;
    final uri = Uri.parse('ws://34.155.156.190:8888/stream');
    _addRelayLog('Connecting to $uri');
    try {
      _relaySocket = await WebSocket.connect(uri.toString());
      _relayConnected = true;
      _addRelayLog('Connected to relay');
      setState(() {});

      // notify user / developer that connection succeeded
      print('Relay connected to $uri');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Relay connected')));

      _relaySocket!.listen((data) {
        String msg;
        if (data is String) {
          msg = data;
        } else if (data is List<int>) {
          msg = utf8.decode(data);
        } else {
          msg = data.toString();
        }
        _addRelayMessage(msg);
      }, onDone: () {
        _addRelayLog('Relay socket closed');
        _relayConnected = false;
        _relaySocket = null;
        setState(() {});
      }, onError: (e) {
        _addRelayLog('Relay socket error: $e');
        _relayConnected = false;
        _relaySocket = null;
        setState(() {});
      });
    } catch (e) {
      _addRelayLog('Failed to connect: $e');
      _relayConnected = false;
      _relaySocket = null;
      rethrow;
    }
  }

  Future<void> _disconnectRelaySocket() async {
    if (_relaySocket == null) return;
    try {
      _addRelayLog('Disconnecting from relay');
      await _relaySocket!.close();
    } catch (e) {
      _addRelayLog('Error while disconnecting: $e');
    } finally {
      _relaySocket = null;
      _relayConnected = false;
      setState(() {});
      // notify user / developer that connection closed
      print('Relay disconnected');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Relay disconnected')));
    }
  }

  void _addRelayLog(String l) {
    final ts = DateTime.now().toIso8601String();
    _relayLogs.insert(0, '[$ts] $l');
    if (_relayLogs.length > 50) _relayLogs.removeRange(50, _relayLogs.length);
    setState(() {});
  }

  Future<void> _addRelayMessage(String m) async {
    final ts = DateTime.now().toIso8601String();
    _relayMessages.insert(0, '[$ts] ${_shortPreview(m, 400)}');
    if (_relayMessages.length > 200) _relayMessages.removeRange(200, _relayMessages.length);
    _addRelayLog('Received message');

    // Defer adding to history until we compute device GPS so history entries
    // match the notification and UI (we will call addHistoryFromRelay below
    // after attempting to get device location and formatting).

    // If payload is JSON and contains driver/device fields, build a readable
    // sentence and create an AlertItem so it appears in the active alert card.
    try {
      var parsed = jsonDecode(m);
      if (parsed is Map) {
        // relay server may wrap the actual event in a `payload` field
        if (parsed.containsKey('payload') && parsed['payload'] is Map) {
          parsed = parsed['payload'];
        }

        try {
          // Try to obtain device GPS first (short timeout). If available, pass
          // device coordinates to the formatter so distance is computed from phone.
          double? userLat;
          double? userLon;
          try {
            final pos = await LocationService.instance.getCurrentPosition();
            if (pos != null) {
              userLat = pos.latitude;
              userLon = pos.longitude;
            } else {
              final last = await LocationService.instance.getLastKnownPosition();
              if (last != null) {
                userLat = last.latitude;
                userLon = last.longitude;
              }
            }
          } catch (_) {
            // ignore location failures and fall back to broker or emulator coords
          }

          // Use centralized formatter so notification, app UI and history share identical content
          final formatted = svc.formatRelayPayload(parsed, userLat: userLat, userLon: userLon);
          final String title = formatted['title'] as String? ?? 'Relay Event';
          final String subtitle = formatted['subtitle'] as String? ?? parsed.toString();
          final String type = formatted['type'] as String? ?? 'relay';
          final double? meters = formatted['meters'] as double?;
          final String distanceText = formatted['distanceText'] as String? ?? '';

          // Add active alert (shown in home screen)
          final newAlert = svc.createAlert(title: title, subtitle: subtitle, type: type, distance: distanceText);
          svc.addAlert(newAlert);
          _addRelayLog('Converted relay JSON into active alert');

          // Save to history using the same formatter and device GPS (if any)
          try {
            svc.addHistoryFromRelay(m, userLat: userLat, userLon: userLon);
          } catch (e) {
            print('[RELAY] Failed to add to history: $e');
          }

          // Show a local notification with the same formatted body
          try {
            await NotificationService().showHighRiskAlert(title: title, body: subtitle, data: {'type': type, 'distance_meters': meters?.toInt()});
          } catch (e) {
            print('[NOTIF] Failed to show notification: $e');
          }

          // Accident-specific alert (accented notification)
          if ((type == 'accident' || type == 'Accident') && meters != null) {
            try {
              final int rounded = meters.toInt();
              NotificationService().showAccidentAheadAlert(meters: rounded);
            } catch (e) {
              print('[NOTIF] Failed to show accident notification: $e');
            }
          }
        } catch (e) {
          print('[RELAY] Failed to create/add alert: $e');
        }
      }
    } catch (e) {
      // not JSON or failed to parse — ignore
    }

    // show a short, nicely formatted popup to the user
    if (mounted) {
      final preview = _shortPreview(m);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(preview),
          duration: const Duration(seconds: 4),
        ),
      );
    }

    setState(() {});
  }

  String _shortPreview(String s, [int max = 80]) {
    final one = s.replaceAll('\n', ' ').replaceAll('\r', ' ');
    return (one.length <= max) ? one : '${one.substring(0, max)}...';
  }
}