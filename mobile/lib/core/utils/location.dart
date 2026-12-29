import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Resultado de buscar la ubicación: la posición o el motivo por el que no hay.
class LocationResult {
  const LocationResult.found(Position this.position, {this.isLast = false})
      : issue = null;
  const LocationResult.failed(String this.issue)
      : position = null,
        isLast = false;
  final Position? position;
  final String? issue;

  /// Es la última conocida porque la nueva tardó demasiado.
  final bool isLast;
}

Future<LocationResult> findLocation(
    {Duration limit = const Duration(seconds: 10)}) async {
  const off = LocationResult.failed(
      'La ubicación (GPS) está apagada. Enciéndela para filtrar por distancia.');
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return off;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.failed(
          'El permiso de ubicación está bloqueado. Actívalo en los ajustes para filtrar por distancia.');
    }
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      return const LocationResult.failed(
          'Sin permiso de ubicación no podemos filtrar por distancia.');
    }
    return LocationResult.found(
        await Geolocator.getCurrentPosition().timeout(limit));
  } on LocationServiceDisabledException {
    return off;
  } on TimeoutException {
    final last = await _lastKnown();
    return last == null
        ? const LocationResult.failed(
            'La ubicación está tardando demasiado. Inténtalo de nuevo, si puedes al aire libre.')
        : LocationResult.found(last, isLast: true);
  } catch (_) {
    return const LocationResult.failed(
        'No se pudo obtener la ubicación. Inténtalo de nuevo.');
  }
}

Future<Position?> _lastKnown() async {
  try {
    return await Geolocator.getLastKnownPosition();
  } catch (_) {
    return null; // El navegador no la ofrece.
  }
}
