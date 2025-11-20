import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/alert_settings_service.dart';

class AlertCustomizationScreen extends StatelessWidget {
  const AlertCustomizationScreen({super.key});

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 18.0, bottom: 8),
        child: Align(
            alignment: Alignment.centerLeft,
            child: Text(text.toUpperCase(), style: GoogleFonts.inter(color: const Color(0xFF94A0B6), fontSize: 12, letterSpacing: 1.0))),
      );

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(14)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AlertSettingsService>();
    return Scaffold(
      backgroundColor: const Color(0xFF0D122B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        title: Text('Alert Customization', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('Safety Alerts'),
              _card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Drowsy Driver', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      subtitle: Text('Receive alerts for drivers showing signs of fatigue.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                      trailing: Switch.adaptive(
                        value: s.drowsyDriver,
                        onChanged: (v) => context.read<AlertSettingsService>().setDrowsy(v),
                        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                      ),
                    ),
                    const Divider(color: Color(0xFF22303A)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Aggressive Acceleration', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      subtitle: Text('Get notified of sudden and aggressive acceleration nearby.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                      trailing: Switch.adaptive(
                        value: s.aggressiveAcceleration,
                        onChanged: (v) => context.read<AlertSettingsService>().setAggressive(v),
                        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                      ),
                    ),
                    const Divider(color: Color(0xFF22303A)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Hard Braking', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      subtitle: Text('Alerts for sudden braking events ahead, indicating potential hazards.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                      trailing: Switch.adaptive(
                        value: s.hardBraking,
                        onChanged: (v) => context.read<AlertSettingsService>().setHardBraking(v),
                        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                      ),
                    ),
                    const Divider(color: Color(0xFF22303A)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Collision Warning', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      subtitle: Text('Immediate warning of a potential forward collision.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                      trailing: Switch.adaptive(
                        value: s.collisionWarning,
                        onChanged: (v) => context.read<AlertSettingsService>().setCollision(v),
                        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle('Notification Preferences'),
              _card(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Expanded(child: Text('Alert Volume', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white))),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.volume_mute, color: Color(0xFF94A0B6)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: const Color(0xFFEF4444),
                              inactiveTrackColor: const Color(0xFF2A3440),
                              thumbColor: const Color(0xFFEF4444),
                            ),
                            child: Slider.adaptive(
                              value: s.alertVolume,
                              min: 0.0,
                              max: 1.0,
                              onChanged: (v) => context.read<AlertSettingsService>().setVolume(v),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.volume_up, color: Color(0xFF94A0B6)),
                      ],
                    ),
                    const Divider(color: Color(0xFF22303A)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Vibration', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      trailing: Switch.adaptive(
                        value: s.vibration,
                        onChanged: (v) => context.read<AlertSettingsService>().setVibration(v),
                        thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Alert preferences saved.')));
                      Navigator.of(context).maybePop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 12,
                    ),
                    child: Text('Save Changes', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}
