import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/alert_service.dart';
import '../models/alert_item.dart';
import 'package:provider/provider.dart';
import '../services/permissions_service.dart';
import '../widgets/bottom_nav_bar.dart';
// Navigation uses named routes from main.dart; keep imports minimal

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final svc = AlertService.instance;
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    svc.addListener(_onChange);
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    if (svc.isDriving) _waveCtrl.repeat();
  }

  void _onChange() {
    setState(() {
      if (svc.isDriving) {
        if (!_waveCtrl.isAnimating) _waveCtrl.repeat();
      } else {
        _waveCtrl.stop();
      }
    });
  }

  @override
  void dispose() {
    svc.removeListener(_onChange);
    _waveCtrl.dispose();
    super.dispose();
  }

  void _startStopDriving() {
    // Request permissions first and then toggle driving
    final perms = context.read<PermissionsService>();
    perms.requestAll().then((_) {
      if (!mounted) return;
      if (!perms.camera || !perms.location) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Camera and location permissions are required to start monitoring.')));
        return;
      }
      svc.setDriving(!svc.isDriving);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(svc.isDriving ? 'Monitoring started (simulated)' : 'Monitoring stopped')));
    });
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
        color: const Color(0xFFE53E3E),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              const Icon(Icons.car_crash, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: GoogleFonts.inter(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(a.distance, style: GoogleFonts.inter(color: Colors.white70)),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => _dismiss(a),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0x33ffffff),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                child: Text('Dismiss', style: GoogleFonts.inter(color: Colors.white)),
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
        decoration: BoxDecoration(color: const Color(0x1A2B3A51), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Icon(Icons.notifications_off, color: const Color(0x8894A0B6), size: 44),
            const SizedBox(height: 12),
            Text('No other alerts nearby', style: GoogleFonts.inter(color: const Color(0xFF94A0B6), fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text("You'll be notified of any new risks.", style: GoogleFonts.inter(color: const Color(0x8894A0B6))),
          ],
        ),
      ),
    );
  }

  Widget _waves() {
    final width = MediaQuery.of(context).size.width;
    return IgnorePointer(
      child: Center(
        child: AnimatedBuilder(
          animation: _waveCtrl,
          builder: (_, __) {
            final t = _waveCtrl.value;
            final size = lerpDouble(0, width * 1.2, Curves.easeOut.transform(t))!;
            final opacity = (1 - Curves.easeOut.transform(t)).clamp(0.0, 1.0) * 0.18;
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Color.fromRGBO(226, 35, 35, opacity), width: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
  final active = svc.activeAlerts;
    return Scaffold(
      backgroundColor: const Color(0xFF071226),
      drawer: Drawer(
        backgroundColor: const Color(0xFF071226),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(child: Text('SafeNet', style: GoogleFonts.inter(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w700))),
            ListTile(
              leading: const Icon(Icons.person, color: Colors.white),
              title: Text('Profile', style: GoogleFonts.inter(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/profile');
              },
            ),
            ListTile(
              leading: const Icon(Icons.bluetooth, color: Colors.white),
              title: Text('Connect Device', style: GoogleFonts.inter(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/connect');
              },
            ),
            ListTile(
              leading: const Icon(Icons.history, color: Colors.white),
              title: Text('History', style: GoogleFonts.inter(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/history');
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings, color: Colors.white),
              title: Text('Settings', style: GoogleFonts.inter(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/settings');
              },
            ),
            ListTile(
              leading: const Icon(Icons.report, color: Colors.white),
              title: Text('Driving Report', style: GoogleFonts.inter(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).pushNamed('/reports');
              },
            ),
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
                            decoration: BoxDecoration(color: const Color(0x1Affffff), shape: BoxShape.circle),
                            child: const Icon(Icons.menu, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('SafeNet', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                      const Spacer(),
                      Row(
                        children: [
                          _topCircleIcon(Icons.wifi_tethering, Colors.green),
                          const SizedBox(width: 8),
                          _topCircleIcon(Icons.gps_fixed, Colors.green),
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
                        if (svc.isDriving) _waves(),
                        GestureDetector(
                          onTap: _startStopDriving,
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(color: const Color(0xFFE22323), shape: BoxShape.circle, boxShadow: [
                              BoxShadow(color: const Color(0x33E22323), blurRadius: 30, offset: const Offset(0, 12))
                            ]),
                            child: const Center(child: Icon(Icons.play_arrow, color: Colors.white, size: 44)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Start Driving', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0),
                      child: Text(
                        'Press to activate camera & audio for real-time hazard detection.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(color: const Color(0xFF94A0B6)),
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
              Navigator.of(context).pushNamed('/settings');
              break;
            default:
              // Dashboard: stay on this screen
              break;
          }
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFE22323),
        onPressed: () {
          // quick-add an alert for demo (simulate new incoming alert)
          final newAlert = svc.createAlert(title: 'Wrong Way Driver', subtitle: 'Reported on I-80 E', type: 'accident', distance: '');
          svc.addAlert(newAlert);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New alert added')));
        },
        child: const Icon(Icons.add_alert, color: Colors.white),
      ),
    );
  }

  // Nav items are now provided by the shared BottomNavBar widget.

  static Widget _topCircleIcon(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: const Color(0x1734473F), shape: BoxShape.circle),
      child: Icon(icon, color: color),
    );
  }
}