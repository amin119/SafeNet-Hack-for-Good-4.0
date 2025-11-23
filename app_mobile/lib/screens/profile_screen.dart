import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Widget _card(BuildContext context, String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            const SizedBox(width: 6),
            Text(title, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w800)),
          ],
        ),
        const Divider(height: 18, thickness: 1),
        ...children,
      ]),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(child: Text(label, style: GoogleFonts.inter(color: Colors.grey))),
          Text(value, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsService>();
    final medList = <String>[];
    if (s.medicalDiabetes) medList.add('Diabetes');
    if (s.medicalSevereAllergies) medList.add('Severe allergies');
    if (s.medicalEpilepsy) medList.add('Epilepsy');
    if (s.medicalOther.isNotEmpty) medList.add(s.medicalOther);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
        title: Text('My Profile', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _card(context, 'Personal Information', [
                _row('Name', s.name),
                _row('Age', () {
                  if (s.birthDate == null) return '-';
                  final now = DateTime.now();
                  int years = now.year - s.birthDate!.year;
                  final hadBirthdayThisYear = (now.month > s.birthDate!.month) || (now.month == s.birthDate!.month && now.day >= s.birthDate!.day);
                  if (!hadBirthdayThisYear) years -= 1;
                  return years.toString();
                }()),
              ]),

              _card(context, 'Medical Conditions', [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text(medList.isEmpty ? 'None' : medList.join(', '), style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                )
              ]),

              _card(context, 'Vehicle Details', [
                _row('Make', s.carMake.isNotEmpty ? s.carMake : '-'),
                _row('Model', s.carModel.isNotEmpty ? s.carModel : '-'),
                _row('Color', s.carColor),
              ]),

              _card(context, 'Emergency Contact', [
                _row('Name', s.emergencyContactName.isNotEmpty ? s.emergencyContactName : '-'),
                _row('Number', s.emergencyNumber.isNotEmpty ? s.emergencyNumber : '-'),
              ]),

              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.edit, size: 20),
                    label: Text('Edit Profile Setup', style: GoogleFonts.inter(fontWeight: FontWeight.w800)),
                    onPressed: () => Navigator.of(context).pushNamed('/profile/edit'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
