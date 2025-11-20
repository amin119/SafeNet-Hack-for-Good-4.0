import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/permissions_service.dart';
import 'profile_setup_screen.dart';

class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  Widget _row(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(999)),
            child: Center(child: Icon(icon, color: const Color(0xFFEF4444))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(height: 6),
                Text(subtitle, style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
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
      backgroundColor: const Color(0xFF0D122B),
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
                decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(999)),
                child: const Icon(Icons.shield, color: Color(0xFFEF4444), size: 32),
              ),
              const SizedBox(height: 18),
              Text('Permissions Required', style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 12),
              Text('To keep you safe on the road, SafeNet needs a few permissions to function correctly.', textAlign: TextAlign.center, style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
              const SizedBox(height: 22),

              // list
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _row(Icons.location_on_outlined, 'Location Access', 'Needed to detect your position relative to road risks and provide real-time alerts for nearby dangers.'),
                      const Divider(color: Color(0xFF1B2433)),
                      _row(Icons.videocam_outlined, 'Camera Access', 'Required for dashcam functionality to record incidents and analyze road conditions ahead.'),
                      const Divider(color: Color(0xFF1B2433)),
                      _row(Icons.mic_none, 'Microphone Access', 'Used to listen for emergency vehicle sirens and other critical audio cues to enhance your awareness.'),
                      const Divider(color: Color(0xFF1B2433)),
                      _row(Icons.notifications_none, 'Notifications', 'Essential for delivering immediate, critical safety alerts directly to your device.'),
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
                    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    elevation: 18,
                      shadowColor: const Color.fromRGBO(239, 68, 68, 0.35),
                  ),
                  child: Text('Enable Permissions', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text('Do It Later', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
