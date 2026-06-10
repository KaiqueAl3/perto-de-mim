import 'package:latlong2/latlong.dart';

/// Uma opção de rota retornada pelo OSRM.
class RouteOption {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;

  const RouteOption({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  String get formattedDistance {
    if (distanceMeters < 1000) return '${distanceMeters.round()} m';
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get formattedDuration {
    final min = (durationSeconds / 60).round();
    if (min < 60) return '$min min';
    final h = min ~/ 60;
    final m = min % 60;
    return '${h}h ${m}min';
  }
}
