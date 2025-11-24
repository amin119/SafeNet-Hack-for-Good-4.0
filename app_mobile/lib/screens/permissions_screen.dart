import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/permissions_service.dart';
import '../services/settings_service.dart';
import '../services/localization.dart';

class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  Widget _row(BuildContext context, IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(999)),
            child: Center(child: Icon(icon, color: Theme.of(context).primaryColor)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
                const SizedBox(height: 6),
                Text(subtitle, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perms = context.watch<PermissionsService>();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(999)),
                child: Icon(Icons.shield, color: Theme.of(context).primaryColor, size: 32),
              ),
              const SizedBox(height: 18),
              Text(t(context, 'permissions_required'), style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 12),
              Text(t(context, 'permissions_description'), textAlign: TextAlign.center, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              const SizedBox(height: 22),

              // list
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _row(context, Icons.location_on_outlined, t(context, 'location_access'), t(context, 'location_access_sub')),
                      Divider(color: Theme.of(context).dividerColor),
                      _row(context, Icons.videocam_outlined, t(context, 'camera_access'), t(context, 'camera_access_sub')),
                      Divider(color: Theme.of(context).dividerColor),
                      _row(context, Icons.notifications_none, t(context, 'notifications_access'), t(context, 'notifications_access_sub')),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton(
                  onPressed: () async {
                    // Request the native notifications permission directly so the OS popup appears
                    await perms.requestNotifications();
                    if (!context.mounted) return;
                    // prefill default profile data (all fields except email/name) so user sees them in Profile Setup
                    try {
                      final s = context.read<SettingsService>();
                      // sensible defaults; user can edit these in Profile Setup
                      s.setCarColor('silver');
                      s.setCarMake('Toyota');
                      s.setCarModel('Corolla');
                      s.setLicensePlate('');
                      s.setEmergencyContactName('Jane Doe');
                      s.setEmergencyNumber('1-800-555-0199');
                      s.setMedicalConditions(diabetes: false, severeAllergies: false, epilepsy: false, other: 'None');
                      await s.setBirthDate(DateTime.now().subtract(const Duration(days: 365 * 25)));
                    } catch (_) {}
                    // proceed to Create Account so user registers then completes Profile Setup
                    Navigator.of(context).pushReplacementNamed('/create');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    elevation: 18,
                      shadowColor: Theme.of(context).primaryColor.withAlpha(89),
                  ),
                  child: Text(t(context, 'enable_permissions'), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  // If the user chooses to skip permissions for now, still prefill defaults and go to Create Account
                  try {
                    final s = context.read<SettingsService>();
                    s.setCarColor('silver');
                    s.setCarMake('Toyota');
                    s.setCarModel('Corolla');
                    s.setLicensePlate('');
                    s.setEmergencyContactName('Jane Doe');
                    s.setEmergencyNumber('1-800-555-0199');
                    s.setMedicalConditions(diabetes: false, severeAllergies: false, epilepsy: false, other: 'None');
                    s.setBirthDate(DateTime.now().subtract(const Duration(days: 365 * 25)));
                  } catch (_) {}
                  Navigator.of(context).pushReplacementNamed('/create');
                },
                child: Text(t(context, 'do_it_later'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
