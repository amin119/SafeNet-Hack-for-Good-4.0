import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';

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

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(color: const Color(0xFF7E8EA0)),
        filled: true,
        fillColor: const Color(0x1A122033),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      );

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 22.0, bottom: 12),
        child: Text(text, style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
      );

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      backgroundColor: const Color(0xFF0D122B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Profile Setup', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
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
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text('Driver Info', style: GoogleFonts.inter(color: const Color(0xFFEF4444), fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: const Color(0x2A94A0B6), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text('Vehicle', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Container(height: 6, width: w * 0.28, decoration: BoxDecoration(color: const Color(0x2A94A0B6), borderRadius: BorderRadius.circular(6))),
                          const SizedBox(height: 8),
                          Text('Privacy', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              _sectionTitle('Driver Details'),

              // Avatar + instruction
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: const Color(0xFF1B2432),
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
                            decoration: BoxDecoration(color: const Color(0xFFEF4444), shape: BoxShape.circle, border: Border.all(color: const Color(0xFF0D122B), width: 2)),
                            padding: const EdgeInsets.all(6),
                            child: const Icon(Icons.edit, color: Colors.white, size: 16),
                          ),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Upload a profile picture (optional)', style: GoogleFonts.inter(color: const Color(0xFF9FA9BB))),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Full name
              Text('Full Name', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 8),
              TextField(controller: _fullNameCtrl, decoration: _inputDecoration('Enter your full name')),

              const SizedBox(height: 14),

              // Email
              Text('Email Address', style: GoogleFonts.inter(fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 8),
              TextField(controller: _emailCtrl, decoration: _inputDecoration('Enter your email address')),

              // Vehicle info
              _sectionTitle('Vehicle Information'),
              Text(
                'This information helps the SafeNet network identify vehicles accurately and provide relevant alerts.',
                style: GoogleFonts.inter(color: const Color(0xFF94A0B6)),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Make', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(controller: _makeCtrl, decoration: _inputDecoration('e.g. Toyota')),
                  ])),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Model', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    TextField(controller: _modelCtrl, decoration: _inputDecoration('e.g. Camry')),
                  ])),
                ],
              ),

              const SizedBox(height: 12),

              Text('License Plate', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(controller: _plateCtrl, decoration: _inputDecoration('Enter license plate')),

              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.lock_outline, color: Color(0xFF94A0B6), size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Your license plate is encrypted and used only for V2X identification.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6)))),
                ],
              ),

              // Privacy section
              _sectionTitle('Your Data, Your Choice'),
              Text('Control how your data contributes to the SafeNet community.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
              const SizedBox(height: 12),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Share Anonymous Location Data', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text('Helps improve traffic flow analytics and hazard detection for everyone.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                trailing: Switch.adaptive(
                  value: _shareLocation,
                  onChanged: (v) => setState(() => _shareLocation = v),
                  thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                  trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                ),
              ),

              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Share Anonymous Crash Data', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text('Contributes to safety research and helps prevent future accidents.', style: GoogleFonts.inter(color: const Color(0xFF94A0B6))),
                trailing: Switch.adaptive(
                  value: _shareCrash,
                  onChanged: (v) => setState(() => _shareCrash = v),
                  thumbColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color(0xFFEF4444) : null),
                  trackColor: WidgetStateProperty.resolveWith((states) => states.contains(WidgetState.selected) ? const Color.fromRGBO(239, 68, 68, 0.4) : null),
                ),
              ),

              const SizedBox(height: 8),
              GestureDetector(
                onTap: () {
                  // open privacy policy
                },
                child: Text('View Full Privacy Policy', style: GoogleFonts.inter(color: const Color(0xFFEF4444))),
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

                      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 10,
                      shadowColor: const Color.fromRGBO(239, 68, 68, 0.45),
                    ),
                    child: Text('Save and Continue', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w800)),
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