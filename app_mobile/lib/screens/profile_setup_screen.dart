import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:io';

import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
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
  // driver details additions
  final _otherConditionsCtrl = TextEditingController();
  final _emergencyNumberCtrl = TextEditingController();
  final _emergencyNameCtrl = TextEditingController();
  DateTime? _birthDate;
  bool _diabetes = false;
  bool _severeAllergies = false;
  bool _epilepsy = false;
  bool _uploading = false;
  String? _localAvatarPath;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _plateCtrl.dispose();
    _otherConditionsCtrl.dispose();
    _emergencyNumberCtrl.dispose();
    _emergencyNameCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Populate controllers from SettingsService after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = context.read<SettingsService>();
      _fullNameCtrl.text = s.name;
      _emailCtrl.text = s.email;
      _makeCtrl.text = s.carMake;
      _modelCtrl.text = s.carModel;
      _plateCtrl.text = s.licensePlate;
      _otherConditionsCtrl.text = s.medicalOther;
      _emergencyNumberCtrl.text = s.emergencyNumber;
      _emergencyNameCtrl.text = s.emergencyContactName;
      setState(() {
        _carColor = s.carColor;
        _birthDate = s.birthDate;
        _diabetes = s.medicalDiabetes;
        _severeAllergies = s.medicalSevereAllergies;
        _epilepsy = s.medicalEpilepsy;
        _localAvatarPath = s.avatarPath.isNotEmpty ? s.avatarPath : null;
      });
    });
  }

  String _formatDate(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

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
    child: Text(text, style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)),
      );

  // Helper to render car color swatches
  Widget _colorCircle(String id, Color color) {
    final selected = _carColor == id;
    return GestureDetector(
      onTap: () => setState(() => _carColor = id),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? Theme.of(context).scaffoldBackgroundColor : Colors.transparent, width: 3),
        ),
        child: selected
            ? Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                ),
              )
            : null,
      ),
    );
  }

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
                        backgroundImage: _localAvatarPath != null
                            ? NetworkImage('$apiBase/${_localAvatarPath!.replaceAll('\\', '/')}') as ImageProvider
                            : const NetworkImage('https://picsum.photos/200'),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: GestureDetector(
                          onTap: () async {
                            final picker = ImagePicker();
                            final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
                            if (picked == null) return;
                            setState(() => _uploading = true);
                            try {
                              final file = File(picked.path);
                              final auth = context.read<AuthService>();
                              final success = await auth.uploadAvatar(file);
                              if (success) {
                                // persist avatar path in SettingsService
                                final settings = context.read<SettingsService>();
                                // AuthService.uploadAvatar already stored avatarPath in SharedPreferences; reload
                                await settings.load();
                                setState(() => _localAvatarPath = settings.avatarPath.isNotEmpty ? settings.avatarPath : null);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'avatar_upload_failed'))));
                              }
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(context, 'avatar_upload_failed'))));
                            } finally {
                              if (mounted) setState(() => _uploading = false);
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)),
                            padding: const EdgeInsets.all(6),
                            child: _uploading ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Theme.of(context).colorScheme.onPrimary, strokeWidth: 2)) : Icon(Icons.edit, color: Theme.of(context).colorScheme.onPrimary, size: 16),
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

              const SizedBox(height: 16),
              // Birth date picker (replaces age group)
              Text('Birth date', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final now = DateTime.now();
                  final initial = _birthDate ?? DateTime(now.year - 25, now.month, now.day);
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => _birthDate = picked);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_birthDate == null ? 'Select your birth date' : _formatDate(_birthDate!), style: GoogleFonts.inter(color: _birthDate == null ? Theme.of(context).colorScheme.onSurface.withAlpha(150) : Theme.of(context).colorScheme.onSurface)),
                      const Icon(Icons.calendar_today, size: 18),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Medical Conditions
              Text('Medical Conditions', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              Text('Relevant in an emergency. Shared only with first responders.', style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(180))),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('Diabetes', style: GoogleFonts.inter())),
                  Switch.adaptive(value: _diabetes, onChanged: (v) => setState(() => _diabetes = v)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Text('Severe Allergies', style: GoogleFonts.inter())),
                  Switch.adaptive(value: _severeAllergies, onChanged: (v) => setState(() => _severeAllergies = v)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Text('Epilepsy / Seizures', style: GoogleFonts.inter())),
                  Switch.adaptive(value: _epilepsy, onChanged: (v) => setState(() => _epilepsy = v)),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: _otherConditionsCtrl, decoration: _inputDecoration(context, 'Other specific conditions (e.g. Penicillin allergy)')),
              const SizedBox(height: 12),
              // Emergency contact name
              Text('Primary contact name', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              TextField(
                controller: _emergencyNameCtrl,
                decoration: _inputDecoration(context, 'Contact name (e.g. Jane Doe)'),
              ),
              const SizedBox(height: 12),
              // Emergency contact number
              Text('Emergency number to call', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
              const SizedBox(height: 8),
              TextField(
                controller: _emergencyNumberCtrl,
                keyboardType: TextInputType.phone,
                decoration: _inputDecoration(context, 'Emergency number (e.g. +1 555 555 5555)'),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 12),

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

              // Car color selection (visual pills)
              Text(t(context, 'car_color'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _colorCircle('silver', Colors.grey[350]!),
                  const SizedBox(width: 8),
                  _colorCircle('black', Colors.black),
                  const SizedBox(width: 8),
                  _colorCircle('white', Colors.white),
                  const SizedBox(width: 8),
                  _colorCircle('red', const Color(0xFFE53935)),
                  const SizedBox(width: 8),
                  _colorCircle('blue', const Color(0xFF1E88E5)),
                  const SizedBox(width: 8),
                  _colorCircle('green', const Color(0xFF43A047)),
                  const SizedBox(width: 8),
                  _colorCircle('yellow', const Color(0xFFFFEB3B)),
                ],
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
                    onPressed: () async {
                      // Save profile data into SettingsService then navigate to Home
                      final settings = context.read<SettingsService>();
                      if (_fullNameCtrl.text.trim().isNotEmpty) settings.setName(_fullNameCtrl.text.trim());
                      if (_emailCtrl.text.trim().isNotEmpty) settings.setEmail(_emailCtrl.text.trim());
                      // persist selected car color
                      settings.setCarColor(_carColor);
                      // persist make/model
                      if (_makeCtrl.text.trim().isNotEmpty) settings.setCarMake(_makeCtrl.text.trim());
                      if (_modelCtrl.text.trim().isNotEmpty) settings.setCarModel(_modelCtrl.text.trim());
                      // persist additional profile fields
                      settings.setBirthDate(_birthDate);
                      settings.setMedicalConditions(
                        diabetes: _diabetes,
                        severeAllergies: _severeAllergies,
                        epilepsy: _epilepsy,
                        other: _otherConditionsCtrl.text.trim().isEmpty ? null : _otherConditionsCtrl.text.trim(),
                      );
                      if (_emergencyNameCtrl.text.trim().isNotEmpty) settings.setEmergencyContactName(_emergencyNameCtrl.text.trim());
                      if (_emergencyNumberCtrl.text.trim().isNotEmpty) settings.setEmergencyNumber(_emergencyNumberCtrl.text.trim());
                      settings.setLicensePlate(_plateCtrl.text.trim());
                      settings.setShareCrashData(_shareCrash);
                      settings.setLocationSharing(_shareLocation);

                      // After completing profile setup: if the user is already authenticated,
                      // send them to Home. If they are not authenticated (onboarding flow),
                      // sign them out and send to Sign In so they can log in.
                      final auth = context.read<AuthService>();
                      final isLoggedIn = auth.accessToken != null && auth.accessToken!.isNotEmpty;
                      if (isLoggedIn) {
                        Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
                      } else {
                        try {
                          await auth.signOut();
                        } catch (_) {}
                        Navigator.of(context).pushNamedAndRemoveUntil('/signin', (route) => false);
                      }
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