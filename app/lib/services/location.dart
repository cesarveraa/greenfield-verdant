import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Centro de Bolivia: punto de partida cuando no hay ubicación.
const defaultLocation = LatLng(-16.5, -64.5);

/// Ubicación actual, o null si está apagada o no se dio permiso. La app
/// funciona igual sin ella.
Future<LatLng?> currentLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final p = await Geolocator.getCurrentPosition().timeout(
      const Duration(seconds: 20),
    );
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}
