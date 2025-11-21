import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/report_service.dart';
import '../models/driving_report.dart';
import 'package:intl/intl.dart';

class DrivingReportScreen extends StatefulWidget {
  final String? period;
  const DrivingReportScreen({super.key, this.period});
  @override
  State<DrivingReportScreen> createState() => _DrivingReportScreenState();
}

class _DrivingReportScreenState extends State<DrivingReportScreen> {
  late Future<DrivingReport> _reportFut;
  String _currentPeriod = '7d';

  @override
  void initState() {
    super.initState();
    // default
    _reportFut = ReportService.instance.fetchReport(period: _currentPeriod);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['period'] is String) {
      _currentPeriod = args['period'];
      _reportFut = ReportService.instance.fetchReport(period: _currentPeriod);
    }
  }

  Color _scoreColor(int score) {
    if (score >= 85) return const Color(0xFF19B24A);
    if (score >= 65) return const Color(0xFFF5A623);
    return const Color(0xFFE23E3E);
  }

  Widget _statCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0F2434),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))),
        const SizedBox(height: 8),
        Text(value, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071226),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(),
        centerTitle: true,
        title: Text('My Driving Report', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: FutureBuilder<DrivingReport>(
        future: _reportFut,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snap.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // period chips
              Row(children: [
                GestureDetector(onTap: () => _setPeriod('7d'), child: _periodChip('Last 7 Days', _currentPeriod == '7d')),
                const SizedBox(width: 8),
                GestureDetector(onTap: () => _setPeriod('month'), child: _periodChip('This Month', _currentPeriod == 'month')),
                const SizedBox(width: 8),
                GestureDetector(onTap: () => _setPeriod('all'), child: _periodChip('All Time', _currentPeriod == 'all')),
              ]),
              const SizedBox(height: 16),

              // Safety score card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFF0F2434), borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Align(alignment: Alignment.centerLeft, child: Text('Your Safety Score', style: GoogleFonts.inter(color: const Color(0xFF9FAEC3)))),
                  const SizedBox(height: 12),
                  Row(children: [
                    // circular score
                    _scoreCircle(report.safetyScore, _scoreColor(report.safetyScore)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const SizedBox(height: 6),
                        Text('${report.safetyScore}/100', style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 6),
                        Text(report.safetyScore >= 85 ? 'Excellent' : (report.safetyScore >= 65 ? 'Good' : 'Needs Improvement'),
                            style: GoogleFonts.inter(color: _scoreColor(report.safetyScore))),
                      ]),
                    )
                  ])
                ]),
              ),
              const SizedBox(height: 16),

              // small stat cards
              Row(children: [
                Expanded(child: _statCard('Total Distance', '${report.totalDistanceMiles.toStringAsFixed(0)} mi')),
                const SizedBox(width: 12),
                Expanded(child: _statCard('Total Trips', '${report.totalTrips}')),
              ]),
              const SizedBox(height: 12),
              _statCard('Detected Incidents', '${report.detectedIncidents}'),
              const SizedBox(height: 16),

              // trend chart card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF0F2434), borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Safety Score Over Time', style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.white)),
                    Text('Last 7 Days  +5%', style: GoogleFonts.inter(color: const Color(0xFF19B24A))),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(height: 160, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8.0), child: ScoreLineChart(data: report.scoreTrend))),
                ]),
              ),
              const SizedBox(height: 18),

              // Recent Trips header
              Text('Recent Trips', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 12),

              // recent trips list
              Column(
                children: report.recentTrips.map((t) => _tripRow(t)).toList(),
              ),
              const SizedBox(height: 36),
            ]),
          );
        },
      ),
    );
  }

  Widget _periodChip(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE22323) : const Color(0x112B3A51),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: GoogleFonts.inter(color: active ? Colors.white : const Color(0xFF9FAEC3), fontWeight: FontWeight.w600)),
    );
  }

  void _setPeriod(String p) {
    setState(() {
      _currentPeriod = p;
      _reportFut = ReportService.instance.fetchReport(period: _currentPeriod);
    });
  }

  Widget _scoreCircle(int score, Color ringColor) {
    return CustomPaint(
      painter: _CircularScorePainter(score: score, ringColor: ringColor),
      size: const Size(120, 120),
    );
  }

  Widget _tripRow(Trip t) {
    final fmt = DateFormat('MMM d, h:mm a');
    Color scoreColor = _scoreColor(t.score);
    IconData icon;
    Color iconBg;
    if (t.iconType == 'good') {
      icon = Icons.check_circle;
      iconBg = const Color(0xFF144E2A);
    } else if (t.iconType == 'warning') {
      icon = Icons.warning_amber_rounded;
      iconBg = const Color(0xFF3E2F14);
    } else {
      icon = Icons.cancel;
      iconBg = const Color(0x4D3E1F1F);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: const Color(0xFF0F2434),
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: CircleAvatar(backgroundColor: iconBg, child: Icon(icon, color: Colors.white)),
          title: Text(t.title, style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: Colors.white)),
          subtitle: Text('${fmt.format(t.date)} • ${t.duration.inMinutes} min', style: GoogleFonts.inter(color: const Color(0xFF9FAEC3))),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.fromARGB(
          (0.12 * 255).round(),
          (scoreColor.r * 255.0).round(),
          (scoreColor.g * 255.0).round(),
          (scoreColor.b * 255.0).round()),
        borderRadius: BorderRadius.circular(10)),
            child: Text('${t.score}', style: GoogleFonts.inter(color: scoreColor, fontWeight: FontWeight.w800)),
          ),
          onTap: () {
            // navigate to trip details later
          },
        ),
      ),
    );
  }
}

// -- chart painter
class ScoreLineChart extends StatelessWidget {
  final List<double> data;
  const ScoreLineChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _ScoreLinePainter(data: data), size: Size.infinite);
  }
}

class _ScoreLinePainter extends CustomPainter {
  final List<double> data;
  _ScoreLinePainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = const Color(0xFFE22323)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final paintFill = Paint()..shader = LinearGradient(colors: [const Color(0x33E22323), Colors.transparent]).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final double minY = data.reduce((a, b) => a < b ? a : b);
    final double maxY = data.reduce((a, b) => a > b ? a : b);
    final double range = (maxY - minY) == 0 ? 1 : (maxY - minY);

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final yNorm = (data[i] - minY) / range;
      final y = size.height - (yNorm * size.height * 0.9) - size.height * 0.05;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
      if (i == data.length - 1) {
        fillPath.lineTo(size.width, size.height);
        fillPath.close();
      }
    }

    // draw fill and line
    canvas.drawPath(fillPath, paintFill);
    canvas.drawPath(path, paintLine);

    // optional small circles
    final dotPaint = Paint()..color = const Color(0xFFE22323);
    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final yNorm = (data[i] - minY) / range;
      final y = size.height - (yNorm * size.height * 0.9) - size.height * 0.05;
      canvas.drawCircle(Offset(x, y), 3.0, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScoreLinePainter oldDelegate) => oldDelegate.data != data;
}

// circular score painter used by _scoreCircle
class _CircularScorePainter extends CustomPainter {
  final int score;
  final Color ringColor;
  _CircularScorePainter({required this.score, required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;
    final bg = Paint()..color = const Color(0xFF14222F)..style = PaintingStyle.fill;
    final ringBg = Paint()
      ..color = const Color(0xFF23343F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    final ring = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bg);
    canvas.drawCircle(center, radius, ringBg);

    final sweep = (score.clamp(0, 100) / 100) * 2 * 3.1415926;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -3.1415926 / 2, sweep, false, ring);
  }

  @override
  bool shouldRepaint(covariant _CircularScorePainter old) => old.score != score || old.ringColor != ringColor;
}