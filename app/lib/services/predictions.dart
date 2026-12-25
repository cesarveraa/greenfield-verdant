import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../config.dart';
import '../models/area.dart';
import '../utils/risk.dart';
import 'nasa_power.dart';

/// Reúne los datos de la NASA y consulta los cuatro modelos: sequía y cultivos
/// en la API, incendio e inundación en el teléfono.
class PredictionService {
  PredictionService({http.Client? client, this.apiUrl = Config.apiUrl})
    : _client = client ?? http.Client(),
      _nasa = NasaPower(client: client);

  final String apiUrl;
  final http.Client _client;
  final NasaPower _nasa;

  Future<Predictions> predict(double latitude, double longitude) async {
    final now = DateTime.now();
    final months = previousMonths(now);
    final (recent, rain) = await (
      _nasa.daily(
        latitude,
        longitude,
        start: now.subtract(const Duration(days: 30)),
        end: now,
      ),
      _nasa.daily(
        latitude,
        longitude,
        start: DateTime(now.year, now.month - 12),
        end: DateTime(now.year, now.month, 0),
        params: const ['PRECTOTCORR'],
      ),
    ).wait;

    final errors = <String>[];
    // Si un modelo falla, los demás resultados se muestran igual.
    Future<T?> attempt<T>(String name, Future<T> Function() run) async {
      try {
        return await run();
      } catch (e) {
        errors.add('$name: $e');
        return null;
      }
    }

    final (drought, crops, flood, fire) = await (
      attempt(
        'Sequía',
        () async =>
            parseDrought(await _post('predecirDrought', droughtInput(recent))),
      ),
      attempt(
        'Cultivos',
        () async => parseCrops(await _post('predecirCrop', cropInput(recent))),
      ),
      attempt(
        'Inundación',
        () => _runLocal(
          'flood_prediction_model.tflite',
          monthlyMeans(rain['PRECTOTCORR'] ?? const {}, months),
        ),
      ),
      attempt(
        'Incendio',
        () async => normalizeFireArea(
          await _runLocal(
            'fire_area_model_optimized.tflite',
            fireInput(recent),
          ),
        ),
      ),
    ).wait;

    return Predictions(
      drought: drought,
      crops: crops ?? const {},
      floodProbability: flood,
      fireHectares: fire,
      errors: errors,
    );
  }

  Future<Map<String, dynamic>> _post(String path, List<double> input) async {
    if (apiUrl.isEmpty) throw Exception('falta configurar API_URL');
    final response = await _client
        .post(
          Uri.parse('$apiUrl/$path'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'input': input}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('la API respondió ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<double> _runLocal(String model, List<double> input) async {
    final interpreter = await Interpreter.fromAsset('assets/models/$model');
    try {
      final output = [
        [0.0],
      ];
      interpreter.run([input], output);
      return output[0][0];
    } finally {
      interpreter.close();
    }
  }
}

double _avg(Map<String, Map<String, double>> d, String p) =>
    mean((d[p] ?? const {}).values);

/// Las 18 variables del modelo de sequía, en el orden en que se entrenó.
const droughtFeatures = [
  'PRECTOTCORR', 'PS', 'QV2M', 'T2M', 'T2MDEW', 'T2MWET', //
  'T2M_MAX', 'T2M_MIN', 'T2M_RANGE', 'TS',
  'WS10M', 'WS10M_MAX', 'WS10M_MIN', 'WS10M_RANGE',
  'WS50M', 'WS50M_MAX', 'WS50M_MIN', 'WS50M_RANGE',
];

List<double> droughtInput(Map<String, Map<String, double>> recent) => [
  for (final f in droughtFeatures) _avg(recent, f),
];

/// N, P, K, temperatura, humedad relativa, pH y lluvia, en ese orden.
///
/// El suelo no se mide: N, P, K y pH son valores fijos de un suelo fértil.
List<double> cropInput(Map<String, Map<String, double>> recent) => [
  100, 90, 100, //
  _avg(recent, 'T2M'),
  _avg(recent, 'RH2M'),
  7,
  _avg(recent, 'PRECTOTCORR') * 30, // mm en un mes
];

/// Variables del modelo de incendio, con las fórmulas de la versión original.
List<double> fireInput(Map<String, Map<String, double>> recent) {
  final t = _avg(recent, 'T2M'), rh = _avg(recent, 'RH2M');
  final wind = _avg(recent, 'WS10M'), pressure = _avg(recent, 'PS');
  return [
    t, rh, wind, pressure, //
    t - (100 - rh) / 5, // punto de rocío aproximado
    t + wind / 10,
    t - pressure / 100,
    _avg(recent, 'PRECTOTCORR'),
  ];
}

const _cropNames = {
  'apple': 'Manzana', 'banana': 'Banana', 'blackgram': 'Frijol mungo negro', //
  'chickpea': 'Garbanzo', 'coconut': 'Coco', 'coffee': 'Café',
  'cotton': 'Algodón', 'grapes': 'Uva', 'jute': 'Yute',
  'kidneybeans': 'Frijol', 'lentil': 'Lenteja', 'maize': 'Maíz',
  'mango': 'Mango', 'mothbeans': 'Frijol polilla',
  'mungbean': 'Frijol mungo', 'muskmelon': 'Melón', 'orange': 'Naranja',
  'papaya': 'Papaya', 'pigeonpeas': 'Gandul', 'pomegranate': 'Granada',
  'rice': 'Arroz', 'watermelon': 'Sandía',
};

/// Cultivos con su probabilidad, del más al menos probable.
Map<String, double> parseCrops(Map<String, dynamic> response) {
  final entries =
      response.entries
          .map(
            (e) => MapEntry(
              _cropNames[e.key] ?? e.key,
              (e.value as num).toDouble(),
            ),
          )
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
  return Map.fromEntries(entries);
}
