import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ReportsListScreen extends StatelessWidget {
  const ReportsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Simulated list of monthly reports (last 6 months)
    final now = DateTime.now();
    final months = List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      return {'label': DateTime(dt.year, dt.month, 1), 'title': DateTimeFormat(dt)};
    });

    return Scaffold(
      appBar: AppBar(title: Text('Monthly Reports', style: GoogleFonts.inter(fontWeight: FontWeight.w700))),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemBuilder: (ctx, idx) {
          final dt = months[idx]['label'] as DateTime;
          final title = months[idx]['title'] as String;
          return ListTile(
            tileColor: const Color(0xFF0F2434),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            title: Text(title, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w700)),
            subtitle: Text('Summary driving report for $title', style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFF9FAEC3)),
            onTap: () {
              // navigate to DrivingReportScreen with the selected month as period argument
              Navigator.of(context).pushNamed('/reports', arguments: {'period': '${dt.year}-${dt.month}'});
            },
          );
        },
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemCount: months.length,
      ),
    );
  }
}

String DateTimeFormat(DateTime dt) {
  // e.g., Nov 2025
  final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${months[dt.month - 1]} ${dt.year}';
}
