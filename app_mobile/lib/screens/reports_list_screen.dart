import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/localization.dart';

class ReportsListScreen extends StatelessWidget {
  const ReportsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Simulated list of monthly reports (last 6 months)
    final now = DateTime.now();
    final months = List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      return {'label': DateTime(dt.year, dt.month, 1), 'title': formatMonthYear(dt)};
    });

    return Scaffold(
      appBar: AppBar(centerTitle: true, title: Text(t(context, 'monthly_reports'), style: Theme.of(context).appBarTheme.titleTextStyle)),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemBuilder: (ctx, idx) {
          final dt = months[idx]['label'] as DateTime;
          final title = months[idx]['title'] as String;
          return ListTile(
            tileColor: Theme.of(context).cardColor.withAlpha(15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            title: Text(title, style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.w700)),
            subtitle: Text(t(context, 'summary_driving_report_for').replaceAll('{title}', title), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(179))),
            trailing: Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurface.withAlpha(179)),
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

String formatMonthYear(DateTime dt) {
  // e.g., Nov 2025
  final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
  return '${months[dt.month - 1]} ${dt.year}';
}
