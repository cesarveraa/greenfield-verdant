import 'dart:math';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../utils/geometry.dart';

/// Punto de calor detectado por el satélite VIIRS (NASA FIRMS).
class HotSpot {
  const HotSpot(this.position, this.brightness, this.frp, this.detectedAt);

  final LatLng position;
  final double brightness;

  /// Potencia radiativa del fuego, en megavatios.
  final double frp;

  /// Fecha y hora UTC de la detección.
  final String detectedAt;

  bool get isLikelyFire => frp >= 5;
}

/// Focos de los dos últimos días a menos de [radiusKm] de [center].
Future<List<HotSpot>> fetchHotSpots(
  LatLng center, {
  double radiusKm = 15,
  http.Client? client,
}) async {
  if (Config.firmsKey.isEmpty) {
    throw Exception('falta configurar FIRMS_MAP_KEY');
  }
  final response = await (client?.get ?? http.get)(
    firmsUrl(center, radiusKm, Config.firmsKey),
  ).timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw Exception('NASA FIRMS respondió ${response.statusCode}');
  }
  return parseHotSpots(response.body)
      .where((h) => distanceKm(center, h.position) <= radiusKm)
      .toList();
}

/// Sin fecha al final, FIRMS devuelve los datos más recientes.
Uri firmsUrl(LatLng center, double radiusKm, String key) {
  final dLat = radiusKm / 111;
  final dLon = dLat / cos(center.latitude * pi / 180);
  final box = [
    center.longitude - dLon,
    center.latitude - dLat,
    center.longitude + dLon,
    center.latitude + dLat,
  ].map((v) => v.toStringAsFixed(4)).join(',');
  return Uri.parse(
    'https://firms.modaps.eosdis.nasa.gov/api/area/csv/'
    '$key/VIIRS_SNPP_NRT/$box/2',
  );
}

/// Lee el CSV por el nombre de las columnas, no por su posición.
List<HotSpot> parseHotSpots(String csv) {
  final lines = csv
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.isEmpty) return [];
  final header = lines.first.split(',');
  final lat = header.indexOf('latitude'), lon = header.indexOf('longitude');
  final bright = header.indexOf('bright_ti4'), frp = header.indexOf('frp');
  final date = header.indexOf('acq_date'), time = header.indexOf('acq_time');
  if ([lat, lon, bright, frp, date, time].contains(-1)) {
    // FIRMS responde 200 con un mensaje cuando la clave no es válida.
    throw FormatException('Respuesta inesperada de FIRMS: ${lines.first}');
  }
  return [
    for (final c in lines.skip(1).map((l) => l.split(',')))
      HotSpot(
        LatLng(double.parse(c[lat]), double.parse(c[lon])),
        double.parse(c[bright]),
        double.parse(c[frp]),
        '${c[date]} ${c[time].padLeft(4, '0')} UTC',
      ),
  ];
}
