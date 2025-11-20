class AlertItem {
  final String id;
  final String title;
  final String subtitle;
  final String distance;
  final DateTime timestamp;
  final String type; // e.g. 'accident','traffic'
  AlertItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.timestamp,
    required this.type,
  });

  AlertItem copyWith({DateTime? timestamp}) {
    return AlertItem(
      id: id,
      title: title,
      subtitle: subtitle,
      distance: distance,
      timestamp: timestamp ?? this.timestamp,
      type: type,
    );
  }
}