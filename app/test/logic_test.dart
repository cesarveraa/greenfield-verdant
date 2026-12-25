import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:greenfield_verdant/models/area.dart';
import 'package:greenfield_verdant/services/firms.dart';
import 'package:greenfield_verdant/services/image_models.dart';
import 'package:greenfield_verdant/services/nasa_power.dart';
import 'package:greenfield_verdant/services/predictions.dart';
import 'package:greenfield_verdant/utils/geometry.dart';
import 'package:greenfield_verdant/utils/risk.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart' show Colors;

Map<String, dynamic> powerBody(Map<String, double> values) => {
  'properties': {
    'parameter': {
      for (final e in values.entries)
        // El último día todavía no está publicado.
        e.key: {'20250101': e.value, '20250102': e.value, '20250103': -999.0},
    },
  },
};

void main() {
  group('NASA POWER', () {
    test('descarta los días sin publicar (-999)', () {
      final series = parseSeries(powerBody({'T2M': 12}));
      expect(series['T2M'], {'20250101': 12.0, '20250102': 12.0});
      expect(mean(series['T2M']!.values), 12);
    });

    test(
      'sin ningún dato avisa en vez de devolver cero',
      () => expect(() => mean(const []), throwsException),
    );

    test('usa los doce meses completos anteriores', () {
      final months = previousMonths(DateTime(2025, 2, 28));
      expect(months.first, '202402');
      expect(months.last, '202501');
      expect(months.length, 12);
      expect(monthlyMeans({'20240201': 2, '20240202': 4}, ['202402']), [3]);
    });
  });

  group('Entradas de los modelos', () {
    final recent = parseSeries(
      powerBody({
        for (final (i, p) in NasaPower.parameters.indexed) p: i.toDouble(),
      }),
    );
    double at(String p) => NasaPower.parameters.indexOf(p).toDouble();

    test('sequía: 18 variables medidas, en orden', () {
      expect(droughtInput(recent), [for (final f in droughtFeatures) at(f)]);
      expect(droughtInput(recent).length, 18);
    });

    test('cultivos: la humedad relativa va antes que el pH', () {
      expect(cropInput(recent), [
        100,
        90,
        100,
        at('T2M'),
        at('RH2M'),
        7,
        at('PRECTOTCORR') * 30,
      ]);
    });

    test('incendio: 8 variables', () => expect(fireInput(recent).length, 8));
  });

  group('Interpretación', () {
    test('sequía: gana la clase más probable', () {
      final d = parseDrought({'0': 0.1, '3': 0.6, '5': 0.3});
      expect(d.level, 3);
      expect(d.confidence, 0.6);
      expect(droughtName(5), 'Sequía excepcional');
    });

    test('inundación: el riesgo alto se reconoce', () {
      expect(floodName(0.9), startsWith('Alto'));
      expect(floodName(0.1), startsWith('Bajo'));
    });

    test('incendio: no hay áreas negativas', () {
      expect(normalizeFireArea(-4.7), 0);
      expect(normalizeFireArea(3.4), 3.4);
    });

    test('cultivos: traducidos y del más al menos probable', () {
      final crops = parseCrops({'rice': 0.2, 'maize': 0.7, 'coffee': 0.1});
      expect(crops.keys, ['Maíz', 'Arroz', 'Café']);
    });
  });

  test('si un modelo falla, los demás resultados se conservan', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'power.larc.nasa.gov') {
        final months = previousMonths(DateTime.now());
        return http.Response(
          jsonEncode({
            'properties': {
              'parameter': {
                for (final p
                    in request.url.queryParameters['parameters']!.split(','))
                  p: {for (final m in months) '${m}15': 5.0},
              },
            },
          }),
          200,
        );
      }
      return request.url.path.endsWith('predecirCrop')
          ? http.Response('{"maize": 0.8, "rice": 0.2}', 200)
          : http.Response('error', 500);
    });
    final r = await PredictionService(
      client: client,
      apiUrl: 'http://api',
    ).predict(-16.5, -68.1);
    expect(r.crops.keys.first, 'Maíz');
    expect(r.drought, isNull);
    expect(r.errors.join(), contains('Sequía'));
  });

  group('FIRMS', () {
    const csv =
        'latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,'
        'satellite,instrument,confidence,version,bright_ti5,frp,daynight\n'
        '-16.01,-64.02,331.2,0.4,0.4,2025-01-05,612,N,VIIRS,n,2.0NRT,290.1,7.5,N\n'
        '-16.03,-64.05,301.0,0.4,0.4,2025-01-05,612,N,VIIRS,n,2.0NRT,280.0,1.2,N\n';

    test('distingue posible incendio de foco de calor', () {
      final spots = parseHotSpots(csv);
      expect(spots.map((s) => s.isLikelyFire), [true, false]);
      expect(spots.first.detectedAt, '2025-01-05 0612 UTC');
    });

    test(
      'avisa si la clave no es válida',
      () => expect(
        () => parseHotSpots('Invalid MAP_KEY.'),
        throwsFormatException,
      ),
    );

    test('pide solo la zona tocada y sin fecha fija', () {
      final path = firmsUrl(const LatLng(-16, -64), 15, 'CLAVE').path;
      expect(path, endsWith('/2'));
      expect(path, contains('-16.1351'));
    });
  });

  group('Geometría', () {
    // Cuadrado de ~1 km de lado, con los vértices desordenados.
    const points = [
      LatLng(0, 0),
      LatLng(0.008993, 0.008993),
      LatLng(0, 0.008993),
      LatLng(0.008993, 0),
    ];

    test('ordena los vértices y mide 100 hectáreas', () {
      expect(areaHectares(sortAroundCenter(points)), closeTo(100, 0.5));
    });

    test('distancia de un grado de latitud', () {
      expect(
        distanceKm(const LatLng(0, 0), const LatLng(1, 0)),
        closeTo(111.2, 0.2),
      );
    });
  });

  test('un área guardada se recupera igual', () {
    final area = Area(
      name: 'Lote 1',
      color: Colors.green,
      points: const [LatLng(1, 2), LatLng(3, 4), LatLng(5, 6)],
      drought: const Drought(2, 0.4),
      floodProbability: 0.7,
      fireHectares: 3.4,
      crop: 'Maíz',
      cropProbability: 0.6,
    );
    final copy = Area.fromMap('x', area.toMap());
    expect(copy.toMap(), area.toMap());
    final context = copy.toAssistantContext();
    expect(context, contains('Sequía moderada'));
    expect(context, contains('Alto riesgo de inundación'));
    expect(context, contains('3.4 ha'));
  });

  test('las fotos se preparan con la escala de cada modelo', () {
    final photo = img.Image(width: 4, height: 4);
    img.fill(photo, color: img.ColorRgb8(255, 0, 51));
    final Uint8List png = img.encodePng(photo);
    expect(preprocess((png, 2, 2, 1)).take(3), [255, 0, 51]);
    expect(preprocess((png, 2, 2, 1 / 255))[2], closeTo(0.2, 1e-6));
    expect(diseaseLabels.length, 38);
    expect(bestLabel([0.1, 0.7, 0.2, 0, 0], cropLabels).name, 'Maíz');
  });
}
