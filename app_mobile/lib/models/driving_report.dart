class Trip {
  final String id;
  final String title;
  final DateTime date;
  final Duration duration;
  final double distanceMiles;
  final int score; // 0-100
  final String iconType; // 'good','warning','bad'

  Trip({
    required this.id,
    required this.title,
    required this.date,
    required this.duration,
    required this.distanceMiles,
    required this.score,
    required this.iconType,
  });
}

class DrivingReport {
  final int safetyScore; // 0-100
  final double totalDistanceMiles;
  final int totalTrips;
  final int detectedIncidents;
  final List<double> scoreTrend; // e.g. last 7 days
  final List<Trip> recentTrips;

  DrivingReport({
    required this.safetyScore,
    required this.totalDistanceMiles,
    required this.totalTrips,
    required this.detectedIncidents,
    required this.scoreTrend,
    required this.recentTrips,
  });
}