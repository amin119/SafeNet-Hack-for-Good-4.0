import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../services/auth_service.dart';
// Navigation uses named routes defined in main.dart

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
            color: Color(0xFF9AA3B2), fontSize: 12, letterSpacing: 1.0),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111621),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
  final s = Provider.of<SettingsService>(context);
  final auth = Provider.of<AuthService>(context);
    final textStyle = const TextStyle(color: Colors.white, fontSize: 16);
    final subText = const TextStyle(color: Color(0xFF9AA3B2), fontSize: 13);

    return Scaffold(
      backgroundColor: const Color(0xFF0F1720),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            onPressed: () => Navigator.of(context).maybePop()),
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Profile card
              _card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(4),
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.grey[700],
                    child: const Icon(Icons.directions_car, color: Colors.white),
                  ),
                  title: Text(s.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                  subtitle: Text(auth.userEmail ?? s.email, style: subText),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF9AA3B2)),
                ),
              ),

              _sectionTitle('Integrations'),
              _card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: Colors.red[600], borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.videocam, color: Colors.white),
                      ),
                      title: Text('In-Car Camera', style: textStyle),
                      subtitle: Text(s.inCarCamera ? 'Connected' : 'Disconnected', style: TextStyle(color: s.inCarCamera ? Colors.red[300] : Color(0xFF9AA3B2))),
                      trailing: Switch(
                        value: s.inCarCamera,
                        thumbColor: WidgetStateProperty.all(Colors.white),
                        trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Colors.red : null),
                        onChanged: s.setInCarCamera,
                      ),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.watch, color: Colors.white),
                      ),
                      title: Text('Smartwatch', style: textStyle),
                      subtitle: Text(s.smartwatch ? 'Connected' : 'Disconnected', style: subText),
                      trailing: Switch(
                        value: s.smartwatch,
                        onChanged: s.setSmartwatch,
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle('Notifications'),
              _card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Alert Types', style: textStyle),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${s.alertTypes} Enabled', style: subText),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right, color: Color(0xFF9AA3B2)),
                        ],
                      ),
                      onTap: () => Navigator.of(context).pushNamed('/alerts'),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Alert Sound & Volume', style: textStyle),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.volume_down, color: Color(0xFF9AA3B2)),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    activeTrackColor: Colors.red,
                                    inactiveTrackColor: Colors.grey,
                                    thumbColor: Colors.red,
                                  ),
                                  child: Slider.adaptive(
                                    value: s.volume,
                                    min: 0.0,
                                    max: 1.0,
                                    onChanged: s.setVolume,
                                  ),
                                ),
                              ),
                              const Icon(Icons.volume_up, color: Color(0xFF9AA3B2)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Haptic Feedback', style: textStyle),
                      trailing: Switch(value: s.hapticFeedback, onChanged: s.setHapticFeedback),
                    ),
                  ],
                ),
              ),

              _sectionTitle('Privacy & Data'),
              _sectionTitle('Appearance'),
              _card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Dark Mode', style: textStyle),
                      subtitle: Text('Toggle app theme between dark and light.', style: subText),
                      trailing: Switch(value: s.isDark, onChanged: s.setIsDark),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Language', style: textStyle),
                      subtitle: Text(s.locale == 'en' ? 'English' : 'Français', style: subText),
                      trailing: DropdownButton<String>(
                        value: s.locale,
                        dropdownColor: const Color(0xFF0F1720),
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
              _card(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Location Sharing', style: textStyle),
                      subtitle: Text('Share anonymous data to improve the SafeNet mesh for everyone.', style: subText),
                      trailing: Switch(value: s.locationSharing, onChanged: s.setLocationSharing),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Data Management', style: textStyle),
                      trailing: const Icon(Icons.chevron_right, color: Color(0xFF9AA3B2)),
                      onTap: () => Navigator.of(context).pushNamed('/data'),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Privacy Policy', style: textStyle),
                      trailing: const Icon(Icons.open_in_new, color: Color(0xFF9AA3B2)),
                      onTap: () => Navigator.of(context).pushNamed('/privacy'),
                    ),
                    const Divider(color: Color(0xFF1F2933)),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Terms of Service', style: textStyle),
                      trailing: const Icon(Icons.open_in_new, color: Color(0xFF9AA3B2)),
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
                child: const Text('Log Out', style: TextStyle(color: Color(0xFFE85B57), fontSize: 16)),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18.0),
                child: ElevatedButton(
                  onPressed: () {
                    s.deleteAccount();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE85B57),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    minimumSize: const Size.fromHeight(48),
                    elevation: 0,
                  ),
                  child: const Text('Delete Account', style: TextStyle(fontWeight: FontWeight.bold)),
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