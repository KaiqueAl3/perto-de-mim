import 'package:latlong2/latlong.dart';

/// Um trajeto percorrido: lista de pontos com início e fim.
class Track {
  final List<LatLng> points;
  final DateTime start;
  final DateTime end;

  const Track({
    required this.points,
    required this.start,
    required this.end,
  });

  Duration get duration => end.difference(start);

  /// Distância total aproximada em metros (soma dos segmentos).
  double get distanceMeters {
    const distance = Distance();
    double total = 0;
    for (var i = 1; i < points.length; i++) {
      total += distance(points[i - 1], points[i]);
    }
    return total;
  }

  String get formattedDistance {
    final d = distanceMeters;
    if (d < 1000) return '${d.round()} m';
    return '${(d / 1000).toStringAsFixed(2)} km';
  }

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'points': points.map((p) => [p.latitude, p.longitude]).toList(),
      };

  factory Track.fromJson(Map<String, dynamic> j) {
    final raw = (j['points'] as List<dynamic>? ?? []);
    return Track(
      start: DateTime.tryParse(j['start'] as String? ?? '') ?? DateTime.now(),
      end: DateTime.tryParse(j['end'] as String? ?? '') ?? DateTime.now(),
      points: raw
          .whereType<List<dynamic>>()
          .map((p) => LatLng(
                (p[0] as num).toDouble(),
                (p[1] as num).toDouble(),
              ))
          .toList(),
    );
  }
}
