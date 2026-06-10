import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../models/place.dart';

class OverpassService {
  static const _endpoint = 'https://overpass-api.de/api/interpreter';
  static const _timeout = Duration(seconds: 20);

  /// FIX (mapping estrito): cada categoria busca EXCLUSIVAMENTE seus tipos.
  /// "Compras" agora usa uma whitelist de varejo não-alimentício — antes
  /// `[shop]` cru trazia padarias/mercados (shop=bakery) na categoria errada.
  static const tagFilters = {
    'Restaurantes': '[amenity~"^(restaurant|fast_food|food_court|bbq)\$"]',
    'Cafés': '[amenity=cafe]',
    'Farmácias': '[amenity=pharmacy]',
    'Compras':
        '[shop~"^(mall|department_store|clothes|shoes|electronics|jewelry|cosmetics|books|toys|sports|furniture|gift|variety_store|mobile_phone)\$"]',
    'Lazer':
        '[leisure~"^(park|garden|playground|sports_centre|fitness_centre)\$"]',
    'Pontos de interesse':
        '[tourism~"^(attraction|museum|viewpoint|artwork|gallery)\$"]',
    // chaves legadas (compatibilidade)
    'Comer': '[amenity~"^(restaurant|fast_food|food_court|bbq)\$"]',
    'Café': '[amenity=cafe]',
    'Passear/Lazer': '[leisure~"^(park|garden|playground|sports_centre)\$"]',
    'Saúde/Farmácia': '[amenity=pharmacy]',
    'Outro': '[amenity~"^(bar|pub|cinema|theatre|library)\$"]',
  };

  /// Categorias exibidas como chips na aba Mapa.
  static const mapCategories = [
    'Restaurantes',
    'Cafés',
    'Farmácias',
    'Compras',
    'Lazer',
    'Pontos de interesse',
  ];

  Future<List<Place>> searchPlaces({
    required double lat,
    required double lon,
    required String category,
    required int radiusMeters,
    int limit = 40,
  }) async {
    final tagFilter = tagFilters[category] ?? '[amenity]';
    // PRECISÃO: 'nwr' + 'out center' captura nós, vias E relações (lugares
    // mapeados como polígonos antes eram ignorados), com coordenada de centro.
    final query =
        '[out:json][timeout:18];nwr(around:$radiusMeters,$lat,$lon)$tagFilter;out center $limit;';
    return _runQuery(query, lat: lat, lon: lon, category: category);
  }

  /// FIX (busca livre): busca por NOME (ex.: "churrascaria") dentro do raio,
  /// case-insensitive, e ordena por proximidade. Resultados cujo nome contém
  /// o termo exato vêm primeiro -> prioriza relevância + distância do usuário.
  Future<List<Place>> searchByText({
    required double lat,
    required double lon,
    required String term,
    required int radiusMeters,
    int limit = 40,
  }) async {
    final safe = term.trim().replaceAll(RegExp(r'["\\]'), '');
    if (safe.isEmpty) return [];
    final query =
        '[out:json][timeout:18];nwr(around:$radiusMeters,$lat,$lon)["name"~"$safe",i];out center $limit;';

    final places =
        await _runQuery(query, lat: lat, lon: lon, category: 'Busca: $term');

    final lower = safe.toLowerCase();
    places.sort((a, b) {
      final aExact = a.name.toLowerCase().contains(lower) ? 0 : 1;
      final bExact = b.name.toLowerCase().contains(lower) ? 0 : 1;
      if (aExact != bExact) return aExact - bExact; // termo exato primeiro
      return a.distanceMeters.compareTo(b.distanceMeters); // depois proximidade
    });
    return places;
  }

  // ── Executor + parsing comum ───────────────────────────────────────────────
  Future<List<Place>> _runQuery(
    String query, {
    required double lat,
    required double lon,
    required String category,
  }) async {
    final response = await http
        .post(Uri.parse(_endpoint), body: {'data': query}).timeout(_timeout);

    if (response.statusCode != 200) {
      throw Exception('Overpass API retornou ${response.statusCode}');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final elements = (data['elements'] as List<dynamic>? ?? []);

    // BUG/PRECISÃO: vias e relações trazem coords em 'center', não em lat/lon.
    final places = <Place>[];
    for (final e in elements.whereType<Map<String, dynamic>>()) {
      final tags = e['tags'] as Map<String, dynamic>?;
      final name = tags?['name'] as String?;
      if (name == null) continue;

      final num? eLat = e['lat'] ?? (e['center']?['lat']);
      final num? eLon = e['lon'] ?? (e['center']?['lon']);
      if (eLat == null || eLon == null) continue;

      places.add(Place(
        name: name,
        category: category,
        latitude: eLat.toDouble(),
        longitude: eLon.toDouble(),
        distanceMeters: Geolocator.distanceBetween(
            lat, lon, eLat.toDouble(), eLon.toDouble()),
      ));
    }

    // PERFORMANCE/UX: remove duplicatas (mesmo nome aparecia como nó + via),
    // mantendo a ocorrência mais próxima.
    final byName = <String, Place>{};
    for (final p in places) {
      final existing = byName[p.name];
      if (existing == null || p.distanceMeters < existing.distanceMeters) {
        byName[p.name] = p;
      }
    }

    return byName.values.toList()
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
  }
}
