import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../utils/geometry.dart';
import '../utils/risk.dart';

/// Resultado de los modelos para un área. Lo que no se pudo calcular queda en
/// null: nunca se muestra como "sin riesgo".
class Predictions {
  const Predictions({
    this.drought,
    this.floodProbability,
    this.fireHectares,
    this.crops = const {},
    this.errors = const [],
  });

  final Drought? drought;
  final double? floodProbability;
  final double? fireHectares;

  /// Probabilidad (0 a 1) de cada cultivo.
  final Map<String, double> crops;
  final List<String> errors;
}

class Area {
  const Area({
    required this.name,
    required this.color,
    required this.points,
    this.id = '',
    this.drought,
    this.floodProbability,
    this.fireHectares,
    this.crop,
    this.cropProbability,
  });

  final String id;
  final String name;
  final Color color;
  final List<LatLng> points;
  final Drought? drought;
  final double? floodProbability;
  final double? fireHectares;
  final String? crop;
  final double? cropProbability;

  LatLng get center => centroid(points);

  factory Area.fromMap(String id, Map<String, dynamic> data) {
    final level = data['droughtLevel'] as num?;
    return Area(
      id: id,
      name: data['name'] as String,
      color: Color((data['color'] as num).toInt()),
      points: [
        for (final p in data['points'] as List)
          LatLng(
            (p['latitude'] as num).toDouble(),
            (p['longitude'] as num).toDouble(),
          ),
      ],
      drought: level == null
          ? null
          : Drought(
              level.toInt(),
              (data['droughtConfidence'] as num?)?.toDouble() ?? 0,
            ),
      floodProbability: (data['floodProbability'] as num?)?.toDouble(),
      fireHectares: (data['fireHectares'] as num?)?.toDouble(),
      crop: data['crop'] as String?,
      cropProbability: (data['cropProbability'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'color': color.toARGB32(),
    'points': [
      for (final p in points)
        {'latitude': p.latitude, 'longitude': p.longitude},
    ],
    'droughtLevel': drought?.level,
    'droughtConfidence': drought?.confidence,
    'floodProbability': floodProbability,
    'fireHectares': fireHectares,
    'crop': crop,
    'cropProbability': cropProbability,
  };

  Polygon toPolygon({VoidCallback? onTap}) => Polygon(
    polygonId: PolygonId(id.isEmpty ? 'area' : id),
    points: points,
    strokeColor: Colors.black,
    strokeWidth: 3,
    fillColor: color.withValues(alpha: 0.3),
    consumeTapEvents: onTap != null,
    onTap: onTap,
  );

  Future<Set<Marker>> toMarkers({VoidCallback? onTap}) async {
    final icon = await dotMarker(color);
    return {
      for (final (i, p) in points.indexed)
        Marker(
          markerId: MarkerId('$id-$i'),
          position: p,
          icon: icon,
          onTap: onTap,
        ),
    };
  }

  /// Lo que el asistente necesita saber del área.
  String toAssistantContext() {
    const none = 'sin datos';
    final d = drought, flood = floodProbability, fire = fireHectares;
    return [
      'Área agrícola: $name',
      'Superficie: ${areaHectares(points).toStringAsFixed(2)} ha',
      'Sequía: ${d == null ? none : '${droughtName(d.level)} (nivel ${d.level} de 5, confianza ${(d.confidence * 100).round()} %)'}',
      'Inundación: ${flood == null ? none : '${floodName(flood)} (probabilidad ${(flood * 100).round()} %)'}',
      'Incendio: ${fire == null ? none : fireName(fire)}',
      'Cultivo elegido: ${crop ?? 'ninguno'}'
          '${cropProbability == null ? '' : ' (afinidad ${(cropProbability! * 100).round()} %)'}',
    ].join('\n');
  }
}
