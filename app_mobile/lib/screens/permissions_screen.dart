import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/permissions_service.dart';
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
                      _row(context, Icons.mic_none, t(context, 'microphone_access'), t(context, 'microphone_access_sub')),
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
                    await perms.requestAll();
                    // after enabling, proceed to next step (Profile Setup)
                    if (!context.mounted) return;
                    Navigator.of(context).pushReplacementNamed('/profile');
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
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(t(context, 'do_it_later'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
