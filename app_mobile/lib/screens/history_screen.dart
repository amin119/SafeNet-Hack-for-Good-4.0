import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/alert_service.dart';
import '../models/alert_item.dart';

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
    Color bg;
    IconData icon;
    switch (a.type) {
      case 'accident':
        bg = const Color(0xFF7B1F1F);
        icon = Icons.car_crash;
        break;
      case 'traffic':
        bg = const Color(0xFF7B5E1F);
        icon = Icons.traffic;
        break;
      case 'roadwork':
        bg = const Color(0xFF1F7B45);
        icon = Icons.construction;
        break;
      default:
        bg = const Color(0xFF5E6B7B);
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
        color: const Color(0xFF162433),
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: bg,
            child: Icon(icon, color: Colors.white),
          ),
          title: Text(a.title, style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.white)),
          subtitle: Text(a.subtitle, style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))),
          trailing: Text(timeLabel, style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = svc.history;
    return Scaffold(
      backgroundColor: const Color(0xFF071226),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Notification History', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        leading: BackButton(),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            Expanded(
              child: history.isEmpty
                  ? Center(child: Text('No history yet', style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))))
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
                  child: Text('Clear History', style: GoogleFonts.inter(color: const Color(0xFFEF4444))),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}