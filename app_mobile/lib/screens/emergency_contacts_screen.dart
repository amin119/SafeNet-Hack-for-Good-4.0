import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/settings_service.dart';
import '../services/localization.dart';

class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  Future<void> _callNumber(BuildContext context, String number) async {
    final uri = Uri(scheme: 'tel', path: number);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to launch phone app')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Call failed: $e')));
    }
  }

  Widget _contactRow(BuildContext context, String title, String number, {IconData? leadingIcon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Container(
        decoration: BoxDecoration(color: Theme.of(context).cardColor.withAlpha(20), borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: Theme.of(context).primaryColor.withAlpha(18),
              child: Icon(leadingIcon ?? Icons.person, color: Theme.of(context).primaryColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
                  const SizedBox(height: 4),
                  Text(number, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(153))),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Theme.of(context).primaryColor,
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: () => _callNumber(context, number),
                icon: const Icon(Icons.call, color: Colors.white),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    // Default emergency numbers (as in the provided mockup)
    const policeNumber = '110';
    const ambulanceNumber = '119';

    // Use user's emergency contact from SettingsService; fall back to placeholder
    final userName = settings.emergencyContactName.isNotEmpty ? settings.emergencyContactName : 'Add contact';
    final userNumber = settings.emergencyNumber.isNotEmpty ? settings.emergencyNumber : '';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(t(context, 'Emergency Contacts'), style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          child: Column(
            children: [
              _contactRow(context, 'Police', policeNumber, leadingIcon: Icons.shield),
              _contactRow(context, 'Ambulance', ambulanceNumber, leadingIcon: Icons.medical_services),
              _contactRow(context, userName, userNumber.isNotEmpty ? userNumber : 'Not set', leadingIcon: Icons.person),
            ],
          ),
        ),
      ),
    );
  }
}
