import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<Position> obtenerUbicacionActual() async {
    final bool servicioHabilitado = await Geolocator.isLocationServiceEnabled();
    if (!servicioHabilitado) {
      throw Exception(
        'El servicio de ubicación (GPS) está desactivado. Actívalo e inténtalo de nuevo.',
      );
    }

    LocationPermission permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied) {
        throw Exception(
          'Permiso de ubicación denegado. Concédelo para registrar las coordenadas.',
        );
      }
    }

    if (permiso == LocationPermission.deniedForever) {
      throw Exception(
        'El permiso de ubicación está denegado permanentemente. Habilítalo desde los ajustes de Android.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }
}
