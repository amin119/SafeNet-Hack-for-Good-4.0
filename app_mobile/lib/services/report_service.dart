import 'dart:async';
import '../models/driving_report.dart';
import 'package:uuid/uuid.dart';

class ReportService {
  ReportService._internal();
  static final ReportService instance = ReportService._internal();

  // Simulate async fetch (replace with real API)
  Future<DrivingReport> fetchReport({String period = '7d'}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final uid = const Uuid();
    final recent = List<Trip>.generate(3, (i) {
      final dt = DateTime.now().subtract(Duration(days: i + 1));
      return Trip(
        id: uid.v4(),
        title: i == 0 ? 'Trip to Downtown' : (i == 1 ? 'Morning Commute' : 'Drive to Airport'),
        date: dt,
        duration: Duration(minutes: (25 + i * 20)),
        distanceMiles: (12 + i * 8).toDouble(),
        score: i == 0 ? 95 : (i == 1 ? 76 : 52),
        iconType: i == 0 ? 'good' : (i == 1 ? 'warning' : 'bad'),
      );
    });

    // Random-ish trend values for last 7 days (0-100)
    final trend = [88.0, 84.0, 86.0, 85.0, 83.0, 90.0, 88.0];

    return DrivingReport(
      safetyScore: 88,
      totalDistanceMiles: 124,
      totalTrips: 15,
      detectedIncidents: 2,
      scoreTrend: trend,
      recentTrips: recent,
    );
  }
}