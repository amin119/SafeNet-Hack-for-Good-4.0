import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/alert_service.dart';
import '../models/alert_item.dart';
import '../services/localization.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final AlertService svc = AlertService.instance;

  @override
  void initState() {
    super.initState();
    svc.addListener(_onChange);
  }

  @override
  void dispose() {
    svc.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() => setState(() {});

  Widget _row(AlertItem a) {
    final cs = Theme.of(context).colorScheme;
    Color bg;
    IconData icon;
    switch (a.type) {
      case 'accident':
        bg = cs.error;
        icon = Icons.car_crash;
        break;
      case 'traffic':
        bg = cs.secondary;
        icon = Icons.traffic;
        break;
      case 'roadwork':
  bg = cs.primary.withAlpha(179);
        icon = Icons.construction;
        break;
      default:
  bg = cs.onSurface.withAlpha(31);
        icon = Icons.location_on;
    }

    String timeLabel;
    final age = DateTime.now().difference(a.timestamp);
    if (age.inMinutes < 60) {
      timeLabel = '${age.inMinutes} min ago';
    } else if (age.inHours < 24) {
      timeLabel = '${age.inHours} hours ago';
    } else {
      timeLabel = '${age.inDays} days ago';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: bg,
            child: Icon(icon, color: Theme.of(context).colorScheme.onPrimary),
          ),
          title: Text(a.title,
              style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface)),
          subtitle: Text(a.subtitle,
              style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
          trailing: Text(timeLabel,
              style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = svc.history;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(t(context, 'notification_history'), style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: cs.onSurface)),
        leading: BackButton(),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            Expanded(
              child: history.isEmpty
                  ? Center(child: Text(t(context, 'no_history_yet'), style: GoogleFonts.inter(color: Theme.of(context).colorScheme.onSurface.withAlpha(191))))
                  : ListView.builder(
                      itemCount: history.length,
                      itemBuilder: (_, i) => _row(history[i]),
                    ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => svc.clearHistory(),
                  child: Text(t(context, 'clear_history'), style: GoogleFonts.inter(color: cs.error)),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}