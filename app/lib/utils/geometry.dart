import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

const _earthRadiusM = 6371000.0;

double _rad(double degrees) => degrees * pi / 180;

LatLng centroid(List<LatLng> points) => LatLng(
  points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length,
  points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length,
);

/// Ordena los puntos alrededor del centro para que el polígono no se cruce.
List<LatLng> sortAroundCenter(List<LatLng> points) {
  if (points.length < 3) return List.of(points);
  final c = centroid(points);
  double angle(LatLng p) =>
      atan2(p.longitude - c.longitude, p.latitude - c.latitude);
  return List.of(points)..sort((a, b) => angle(a).compareTo(angle(b)));
}

/// Superficie del polígono en hectáreas (suficiente a escala de parcela).
double areaHectares(List<LatLng> points) {
  if (points.length < 3) return 0;
  final c = centroid(points);
  final xy = points
      .map(
        (p) => Offset(
          _rad(p.longitude - c.longitude) *
              _earthRadiusM *
              cos(_rad(c.latitude)),
          _rad(p.latitude - c.latitude) * _earthRadiusM,
        ),
      )
      .toList();
  var sum = 0.0;
  for (var i = 0; i < xy.length; i++) {
    final a = xy[i], b = xy[(i + 1) % xy.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum.abs() / 2 / 10000;
}

double distanceKm(LatLng a, LatLng b) {
  final dLat = _rad(b.latitude - a.latitude);
  final dLon = _rad(b.longitude - a.longitude);
  final h =
      pow(sin(dLat / 2), 2) +
      cos(_rad(a.latitude)) * cos(_rad(b.latitude)) * pow(sin(dLon / 2), 2);
  return 2 * _earthRadiusM / 1000 * asin(sqrt(h));
}

Future<BitmapDescriptor> _toBitmap(
  double size,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(bytes!.buffer.asUint8List());
}

/// Punto de color para los vértices de un área.
Future<BitmapDescriptor> dotMarker(Color color) => _toBitmap(
  50,
  (canvas) =>
      canvas.drawCircle(const Offset(25, 25), 25, Paint()..color = color),
);

Future<BitmapDescriptor> iconMarker(IconData icon, Color color) =>
    _toBitmap(48, (canvas) {
      TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontSize: 48,
              fontFamily: icon.fontFamily,
              color: color,
            ),
          ),
        )
        ..layout()
        ..paint(canvas, Offset.zero);
    });
