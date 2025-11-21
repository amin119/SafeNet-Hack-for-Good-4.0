import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../services/auth_service.dart';
import '../services/localization.dart';
// Navigation uses named routes defined in main.dart

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withAlpha(179), fontSize: 12, letterSpacing: 1.0),
      ),
    );
  }

  Widget _card(BuildContext context, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
  final s = Provider.of<SettingsService>(context);
  final auth = Provider.of<AuthService>(context);
  final textStyle = TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16);
  final subText = TextStyle(color: Theme.of(context).colorScheme.onSurface.withAlpha(204), fontSize: 13);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            onPressed: () => Navigator.of(context).maybePop()),
        title: Text(t(context, 'settings')),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Profile card
              _card(context,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(4),
                    leading: CircleAvatar(
                      radius: 28,
                      backgroundColor: Theme.of(context).disabledColor,
                      child: Icon(Icons.directions_car, color: Theme.of(context).colorScheme.onSurface),
                  ),
                  title: Text(s.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 18, fontWeight: FontWeight.w600)),
                  subtitle: Text(auth.userEmail ?? s.email, style: subText),
                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                ),
              ),

              _sectionTitle(context, t(context, 'integrations')),
              _card(context,
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.videocam, color: Theme.of(context).colorScheme.onPrimary),
                      ),
                        title: Text(t(context, 'create_account'), style: textStyle),
                        subtitle: Text(s.inCarCamera ? t(context, 'connected') : t(context, 'disconnected'), style: TextStyle(color: s.inCarCamera ? Theme.of(context).primaryColor.withAlpha(179) : Theme.of(context).colorScheme.onSurface.withAlpha(179))),
                      trailing: Switch(
                        value: s.inCarCamera,
                        thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor : null),
                        onChanged: s.setInCarCamera,
                      ),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: Theme.of(context).cardColor.withAlpha(77), borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.watch, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      title: Text(t(context, 'smartwatch'), style: textStyle),
                        subtitle: Text(s.smartwatch ? t(context, 'connected') : t(context, 'disconnected'), style: subText),
                      trailing: Switch(
                        value: s.smartwatch,
                        onChanged: s.setSmartwatch,
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle(context, t(context, 'notifications')),
              _card(context,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'alert_types'), style: textStyle),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${s.alertTypes} Enabled', style: subText),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                        ],
                      ),
                      onTap: () => Navigator.of(context).pushNamed('/alerts'),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t(context, 'alert_sound_volume'), style: textStyle),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                                Icon(Icons.volume_down, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: Theme.of(context).primaryColor,
                                    inactiveTrackColor: Theme.of(context).disabledColor,
                                    thumbColor: Theme.of(context).primaryColor,
                                  ),
                                  child: Slider.adaptive(
                                    value: s.volume,
                                    min: 0.0,
                                    max: 1.0,
                                    onChanged: s.setVolume,
                                  ),
                                ),
                              ),
                                Icon(Icons.volume_up, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'haptic_feedback'), style: textStyle),
                      trailing: Switch(value: s.hapticFeedback, onChanged: s.setHapticFeedback),
                    ),
                  ],
                ),
              ),

              _sectionTitle(context, t(context, 'privacy_and_data')),
              _sectionTitle(context, t(context, 'appearance')),
              _card(context,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'dark_mode'), style: textStyle),
                      subtitle: Text(t(context, 'toggle_theme'), style: subText),
                      trailing: Switch(value: s.isDark, onChanged: s.setIsDark),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'language'), style: textStyle),
                      subtitle: Text(s.locale == 'en' ? t(context, 'english') : t(context, 'french'), style: subText),
                      trailing: DropdownButton<String>(
                        value: s.locale,
                          dropdownColor: Theme.of(context).cardColor,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'fr', child: Text('Français')),
                        ],
                        onChanged: (v) {
                          if (v != null) s.setLocale(v);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              _card(context,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t(context, 'location_sharing'), style: textStyle),
                      subtitle: Text(t(context, 'location_sharing_sub'), style: subText),
                      trailing: Switch(value: s.locationSharing, onChanged: s.setLocationSharing),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Data Management', style: textStyle),
                      trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                      onTap: () => Navigator.of(context).pushNamed('/data'),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Privacy Policy', style: textStyle),
                      trailing: Icon(Icons.open_in_new, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                      onTap: () => Navigator.of(context).pushNamed('/privacy'),
                    ),
                    Divider(color: Theme.of(context).dividerColor),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Terms of Service', style: textStyle),
                      trailing: Icon(Icons.open_in_new, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
                      onTap: () => Navigator.of(context).pushNamed('/terms'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              TextButton(
                onPressed: () async {
                  // Sign out via AuthService and return to Get Started
                  await auth.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushNamedAndRemoveUntil('/getstarted', (r) => false);
                },
                  child: Text(t(context, 'log_out'), style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 16)),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18.0),
                child: ElevatedButton(
                  onPressed: () {
                    s.deleteAccount();
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size.fromHeight(48),
                    elevation: 0,
                  ),
                  child: Text(t(context, 'delete_account'), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}