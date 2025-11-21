import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../services/localization.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  String _carColor = 'silver';
  bool _shareLocation = true;
  bool _shareCrash = false;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(BuildContext context, String hint) => InputDecoration(
        hintText: hint,
  hintStyle: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
        filled: true,
  fillColor: Theme.of(context).cardColor.withAlpha(15),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      );

  Widget _sectionTitle(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(top: 22.0, bottom: 12),
        child: Text(text, style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
      );

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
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
        title: Text(t(context, 'profile_setup'), style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // step indicators
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text(t(context, 'driver_details'), style: GoogleFonts.inter(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withAlpha(43), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text(t(context, 'vehicle_information'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: Theme.of(context).colorScheme.onSurface.withAlpha(43), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text(t(context, 'your_data_your_choice'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle(context, t(context, 'driver_details')),

              // Avatar + instruction
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: Theme.of(context).cardColor,
                        backgroundImage: const NetworkImage('https://picsum.photos/200'), // replace with real avatar if available
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: GestureDetector(
                          onTap: () {
                            // TODO: pick image
                          },
                            child: Container(
                            decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)),
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.edit, color: Theme.of(context).colorScheme.onPrimary, size: 16),
                          ),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t(context, 'upload_profile_picture_optional'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Full name
              Text(t(context, 'full_name'), style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              TextField(controller: _fullNameCtrl, decoration: _inputDecoration(context, t(context, 'enter_full_name'))),

              const SizedBox(height: 14),

              // Email
              Text(t(context, 'email_address'), style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              TextField(controller: _emailCtrl, decoration: _inputDecoration(context, t(context, 'enter_email_address'))),

              // Vehicle info
              _sectionTitle(context, t(context, 'vehicle_information')),
              Text(
                t(context, 'vehicle_info_desc'),
                style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t(context, 'make'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(controller: _makeCtrl, decoration: _inputDecoration(context, t(context, 'e.g._toyota'))),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t(context, 'model'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(controller: _modelCtrl, decoration: _inputDecoration(context, t(context, 'e.g._camry'))),
                  ])),
                ],
              ),

              const SizedBox(height: 12),

              // Car color selection
              Text(t(context, 'car_color'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['silver', 'black', 'white', 'red', 'blue', 'green', 'yellow'].map((c) {
                  final selected = _carColor == c;
                  return ChoiceChip(
                    label: Text(c, style: GoogleFonts.inter(color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface)),
                    selected: selected,
                    onSelected: (_) => setState(() => _carColor = c),
                    selectedColor: Theme.of(context).primaryColor,
                    backgroundColor: Theme.of(context).cardColor,
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              Text(t(context, 'license_plate'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: _plateCtrl, decoration: _inputDecoration(context, t(context, 'enter_license_plate'))),

              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.onSurface.withAlpha(204), size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t(context, 'license_plate_encrypted'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204)))),
                ],
              ),

              // Privacy section
              _sectionTitle(context, t(context, 'your_data_your_choice')),
              Text(t(context, 'control_how_data_contributes'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(204))),
              const SizedBox(height: 12),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t(context, 'location_sharing'), style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text(t(context, 'location_sharing_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
                trailing: Switch.adaptive(
                  value: _shareLocation,
                  onChanged: (v) => setState(() => _shareLocation = v),
                  thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                  trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                ),
              ),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t(context, 'share_crash_data'), style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text(t(context, 'share_crash_data_sub'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
                trailing: Switch.adaptive(
                  value: _shareCrash,
                  onChanged: (v) => setState(() => _shareCrash = v),
                  thumbColor: WidgetStateProperty.all(Theme.of(context).colorScheme.onPrimary),
                  trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? Theme.of(context).primaryColor.withAlpha(102) : null),
                ),
              ),

              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  // open privacy policy
                },
                child: Text(t(context, 'view_full_privacy_policy'), style: GoogleFonts.inter(color: Theme.of(context).primaryColor)),
              ),

              const SizedBox(height: 26),

              // Save button
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      // Save profile data into SettingsService then navigate to Home
                      final settings = context.read<SettingsService>();
                      if (_fullNameCtrl.text.trim().isNotEmpty) settings.setName(_fullNameCtrl.text.trim());
                      if (_emailCtrl.text.trim().isNotEmpty) settings.setEmail(_emailCtrl.text.trim());
                      // persist selected car color
                      settings.setCarColor(_carColor);

                      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 10,
                      shadowColor: Theme.of(context).primaryColor.withAlpha(115),
                    ),
                    child: Text(t(context, 'save_and_continue'), style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}