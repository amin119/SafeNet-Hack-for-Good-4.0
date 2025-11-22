import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/alert_settings_service.dart';
import '../services/localization.dart';

class AlertCustomizationScreen extends StatelessWidget {
  const AlertCustomizationScreen({super.key});

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 18.0, bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text.toUpperCase(),
          style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179), fontSize: 12, letterSpacing: 1.0),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, {required Widget child}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AlertSettingsService>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        title: Text(t(context, 'alert_customization'), style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(context, t(context, 'safety_alerts')),
              _card(context,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'drowsy_driver'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      subtitle: Text(t(context, 'drowsy_driver_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                      trailing: Switch.adaptive(
                        value: s.drowsyDriver,
                        onChanged: (v) => context.read<AlertSettingsService>().setDrowsy(v),
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                      ),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'aggressive_acceleration'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      subtitle: Text(t(context, 'aggressive_acceleration_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                      trailing: Switch.adaptive(
                        value: s.aggressiveAcceleration,
                        onChanged: (v) => context.read<AlertSettingsService>().setAggressive(v),
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                      ),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'hard_braking'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      subtitle: Text(t(context, 'hard_braking_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                      trailing: Switch.adaptive(
                        value: s.hardBraking,
                        onChanged: (v) => context.read<AlertSettingsService>().setHardBraking(v),
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                      ),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'collision_warning'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      subtitle: Text(t(context, 'collision_warning_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                      trailing: Switch.adaptive(
                        value: s.collisionWarning,
                        onChanged: (v) => context.read<AlertSettingsService>().setCollision(v),
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle(context, t(context, 'notification_preferences')),
              _card(context,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Expanded(child: Text(t(context, 'alert_volume'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface))),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.volume_mute, color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Theme.of(context).primaryColor,
                              inactiveTrackColor: Theme.of(context).disabledColor,
                              thumbColor: Theme.of(context).primaryColor,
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
                        Icon(Icons.volume_up, color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
                      ],
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'vibration'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                      trailing: Switch.adaptive(
                        value: s.vibration,
                        onChanged: (v) => context.read<AlertSettingsService>().setVibration(v),
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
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
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'alert_preferences_saved'))));
                      Navigator.of(context).maybePop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 12,
                    ),
                    child: Text(t(context, 'save_changes'), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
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
