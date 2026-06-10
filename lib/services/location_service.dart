import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<Position> getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationServiceException(
        'Serviço de localização desabilitado. Ative o GPS e tente novamente.',
        isPermanent: false,
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationServiceException(
        'Permissão de localização negada. O app precisa dela para funcionar.',
        isPermanent: false,
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Permissão negada permanentemente. Habilite-a nas configurações do app.',
        isPermanent: true,
      );
    }

    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 15),
    );
  }

  Future<void> openAppSettings() => Geolocator.openAppSettings();
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

class LocationServiceException implements Exception {
  final String message;
  final bool isPermanent;

  const LocationServiceException(this.message, {required this.isPermanent});

  @override
  String toString() => message;
}
