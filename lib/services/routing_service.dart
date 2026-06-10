import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/route_option.dart';

/// OSRM público — rotas gratuitas, sem chave. Retorna rota + alternativas.
class RoutingService {
  static const _timeout = Duration(seconds: 20);

  Future<List<RouteOption>> getRoutes({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}'
      '?overview=full&geometries=geojson&alternatives=true',
    );

    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('OSRM retornou ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['code'] != 'Ok') {
      throw Exception('OSRM: rota não encontrada');
    }

    final routes = (data['routes'] as List<dynamic>);
    return routes.whereType<Map<String, dynamic>>().map((r) {
      final coords = (r['geometry']['coordinates'] as List<dynamic>);
      final points = coords
          .whereType<List<dynamic>>()
          .map((c) => LatLng(
                (c[1] as num).toDouble(),
                (c[0] as num).toDouble(),
              ))
          .toList();
      return RouteOption(
        points: points,
        distanceMeters: (r['distance'] as num).toDouble(),
        durationSeconds: (r['duration'] as num).toDouble(),
      );
    }).toList();
  }
}
