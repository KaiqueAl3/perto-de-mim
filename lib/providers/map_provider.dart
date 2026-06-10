import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../models/place.dart';
import '../models/route_option.dart';
import '../services/overpass_service.dart';
import '../services/routing_service.dart';

enum LoadStatus { idle, loading, ready, error, empty }

/// Estado da aba Mapa: POIs por categoria, seleção, rotas e alternativas.
class MapProvider extends ChangeNotifier {
  final _overpass = OverpassService();
  final _routing = RoutingService();

  String _category = OverpassService.mapCategories.first;
  LoadStatus _placesStatus = LoadStatus.idle;
  List<Place> _places = [];
  Place? _selected;
  String _error = '';

  // Rotas
  LoadStatus _routeStatus = LoadStatus.idle;
  List<RouteOption> _routes = [];
  int _routeIndex = 0;
  Place? _routeDestination;

  String get category => _category;
  LoadStatus get placesStatus => _placesStatus;
  List<Place> get places => _places;
  Place? get selected => _selected;
  String get error => _error;

  LoadStatus get routeStatus => _routeStatus;
  List<RouteOption> get routes => _routes;
  int get routeIndex => _routeIndex;
  RouteOption? get activeRoute =>
      _routes.isEmpty ? null : _routes[_routeIndex.clamp(0, _routes.length - 1)];
  Place? get routeDestination => _routeDestination;

  // FEATURE: raio de busca padrão ampliado de 5km -> 10km (10000 m).
  static const int kSearchRadius = 10000;

  Future<void> loadPlaces({
    required double lat,
    required double lon,
    String? category,
    int radius = kSearchRadius,
  }) async {
    if (category != null) _category = category;
    _searchTerm = null; // sai do modo busca livre ao trocar de categoria
    _placesStatus = LoadStatus.loading;
    _selected = null;
    notifyListeners();

    try {
      final result = await _overpass.searchPlaces(
        lat: lat,
        lon: lon,
        category: _category,
        radiusMeters: radius,
        limit: 40,
      );
      _places = result;
      _placesStatus = result.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      _error = 'Não foi possível carregar os lugares. Verifique sua conexão.';
      _places = [];
      _placesStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  // FIX (busca livre): busca por termo exato priorizando proximidade.
  String? _searchTerm;
  String? get searchTerm => _searchTerm;

  Future<void> searchByText({
    required double lat,
    required double lon,
    required String term,
  }) async {
    _searchTerm = term.trim();
    _placesStatus = LoadStatus.loading;
    _selected = null;
    notifyListeners();

    try {
      final result = await _overpass.searchByText(
        lat: lat,
        lon: lon,
        term: _searchTerm!,
        radiusMeters: kSearchRadius,
        limit: 40,
      );
      _places = result;
      _placesStatus = result.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      _error = 'Não foi possível buscar "$term". Verifique sua conexão.';
      _places = [];
      _placesStatus = LoadStatus.error;
    }
    notifyListeners();
  }

  void selectPlace(Place? p) {
    _selected = p;
    notifyListeners();
  }

  Future<void> loadRoute({
    required LatLng origin,
    required Place destination,
  }) async {
    _routeStatus = LoadStatus.loading;
    _routeDestination = destination;
    _routes = [];
    _routeIndex = 0;
    notifyListeners();

    try {
      final routes = await _routing.getRoutes(
        origin: origin,
        destination: LatLng(destination.latitude, destination.longitude),
      );
      _routes = routes;
      _routeStatus =
          routes.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      _routeStatus = LoadStatus.error;
      _error = 'Não foi possível calcular a rota.';
    }
    notifyListeners();
  }

  void selectRoute(int index) {
    if (index >= 0 && index < _routes.length) {
      _routeIndex = index;
      notifyListeners();
    }
  }

  void clearRoute() {
    _routes = [];
    _routeDestination = null;
    _routeStatus = LoadStatus.idle;
    _routeIndex = 0;
    notifyListeners();
  }
}
