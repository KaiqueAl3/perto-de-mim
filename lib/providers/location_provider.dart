import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';

enum LocationStatus { idle, loading, ready, error }

/// Posição atual compartilhada por todas as abas.
class LocationProvider extends ChangeNotifier {
  final _service = LocationService();

  LocationStatus _status = LocationStatus.idle;
  Position? _position;
  String _error = '';
  bool _permanentlyDenied = false;

  LocationStatus get status => _status;
  Position? get position => _position;
  String get error => _error;
  bool get permanentlyDenied => _permanentlyDenied;
  bool get hasLocation => _position != null;

  LatLng? get latLng =>
      _position == null ? null : LatLng(_position!.latitude, _position!.longitude);

  Future<void> init() async {
    if (_status == LocationStatus.loading) return;
    _status = LocationStatus.loading;
    _error = '';
    notifyListeners();

    try {
      _position = await _service.getCurrentPosition();
      _permanentlyDenied = false;
      _status = LocationStatus.ready;
    } on LocationServiceException catch (e) {
      _permanentlyDenied = e.isPermanent;
      _error = e.message;
      _status = LocationStatus.error;
    } catch (e) {
      _error = 'Erro ao obter localização: $e';
      _status = LocationStatus.error;
    }
    notifyListeners();
  }

  Future<void> openAppSettings() => _service.openAppSettings();
  Future<void> openLocationSettings() => _service.openLocationSettings();
}
