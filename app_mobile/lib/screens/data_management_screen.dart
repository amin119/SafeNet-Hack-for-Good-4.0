import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DataManagementScreen extends StatelessWidget {
  const DataManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Management')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Data Management', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Text('You can clear local data stored on this device or export your anonymized driving reports (simulated).', style: GoogleFonts.inter()),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: () { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Local data cleared (simulated)'))); }, child: const Text('Clear Local Data')),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Export started (simulated)'))); }, child: const Text('Export Reports')),
          ]),
        ),
      ),
    );
  }
}
