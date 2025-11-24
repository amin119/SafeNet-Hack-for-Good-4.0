import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/alert_service.dart';
import '../models/alert_item.dart';
import 'package:provider/provider.dart';
import '../services/localization.dart';
import '../services/permissions_service.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/notification_service.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/wave_ripple.dart';
// Navigation uses named routes from main.dart; keep imports minimal

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final svc = AlertService.instance;
  // wave animation moved to reusable WaveRipple widget
  bool _startAnimating = false;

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
      child: Material(
        color: Theme.of(context).primaryColor,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Icon(Icons.car_crash, color: Theme.of(context).colorScheme.onPrimary, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(a.distance, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onPrimary.withAlpha(230))),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => _dismiss(a),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).cardColor.withAlpha(31),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                child: Text(t(context, 'dismiss'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onPrimary)),
              )
            ],
          ),
        ),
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

                            // permissions granted — toggle driving state (WaveRipple will continue because svc.isDriving is true)
                            svc.setDriving(!svc.isDriving);
                            setState(() => _startAnimating = false);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(svc.isDriving ? t(context, 'monitoring_started') : t(context, 'monitoring_stopped'))));
                          },
                          child: RepaintBoundary(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 600),
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                                // reduce blur radii to avoid pixelation and heavy GPU cost on emulators
                                boxShadow: [
                                  BoxShadow(color: Theme.of(context).primaryColor.withAlpha(48), blurRadius: 18, offset: const Offset(0, 10)),
                                  BoxShadow(color: Theme.of(context).primaryColor.withAlpha(56), blurRadius: svc.isDriving ? 20 : 6, spreadRadius: svc.isDriving ? 1 : 0),
                                ],
                              ),
                              child: Center(child: Icon(Icons.play_arrow, color: Theme.of(context).colorScheme.onPrimary, size: 44)),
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
          // quick-add an alert for demo (simulate new incoming alert)
          // capture scaffold messenger and localized string before any async gaps to avoid using BuildContext after await
          final messenger = ScaffoldMessenger.of(context);
          final msg = t(context, 'new_alert_added');
          final newAlert = svc.createAlert(title: 'Wrong Way Driver', subtitle: 'Reported on I-80 E', type: 'accident', distance: '500m');
          svc.addAlert(newAlert);

          // request notification permission (Android 13+ / iOS)
          try {
            final status = await Permission.notification.request();
            if (status.isGranted || status.isLimited) {
              // show a local notification similar to the screenshot (don't await to avoid context-after-await)
              NotificationService().showAccidentAheadAlert(meters: 500);
            }
          } catch (_) {
            // ignore permission errors in debug flow
          }
          messenger.showSnackBar(SnackBar(content: Text(msg)));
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
}