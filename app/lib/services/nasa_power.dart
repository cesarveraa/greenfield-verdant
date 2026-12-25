import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

/// Datos meteorológicos diarios de NASA POWER (https://power.larc.nasa.gov).
class NasaPower {
  NasaPower({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const parameters = [
    'PRECTOTCORR', 'PS', 'QV2M', 'RH2M', 'T2M', 'T2MDEW', 'T2MWET', //
    'T2M_MAX', 'T2M_MIN', 'T2M_RANGE', 'TS',
    'WS10M', 'WS10M_MAX', 'WS10M_MIN', 'WS10M_RANGE',
    'WS50M', 'WS50M_MAX', 'WS50M_MIN', 'WS50M_RANGE',
  ];

  /// Serie por parámetro: `{'T2M': {'20250101': 12.3, ...}, ...}`.
  Future<Map<String, Map<String, double>>> daily(
    double latitude,
    double longitude, {
    required DateTime start,
    required DateTime end,
    List<String> params = parameters,
  }) async {
    final f = DateFormat('yyyyMMdd');
    final response = await _client
        .get(
          Uri.https('power.larc.nasa.gov', '/api/temporal/daily/point', {
            'parameters': params.join(','),
            'community': 'ag',
            'latitude': '$latitude',
            'longitude': '$longitude',
            'start': f.format(start),
            'end': f.format(end),
            'format': 'json',
          }),
        )
        .timeout(const Duration(seconds: 40));
    if (response.statusCode != 200) {
      throw Exception('NASA POWER respondió ${response.statusCode}');
    }
    return parseSeries(jsonDecode(response.body) as Map<String, dynamic>);
  }
}

/// POWER marca con -999 los días que todavía no publicó (normalmente los
/// últimos). Se descartan: usarlos como si fueran datos falsea los modelos.
Map<String, Map<String, double>> parseSeries(Map<String, dynamic> body) {
  final parameter = body['properties']['parameter'] as Map<String, dynamic>;
  return parameter.map(
    (name, series) => MapEntry(name, {
      for (final e in (series as Map<String, dynamic>).entries)
        if ((e.value as num) > -999) e.key: (e.value as num).toDouble(),
    }),
  );
}

double mean(Iterable<double> values) {
  if (values.isEmpty) {
    throw Exception('NASA POWER todavía no publicó datos de esas fechas');
  }
  return values.reduce((a, b) => a + b) / values.length;
}

/// Precipitación media diaria de cada mes, del más antiguo al más reciente.
List<double> monthlyMeans(Map<String, double> series, List<String> months) => [
  for (final month in months)
    mean(
      series.entries.where((e) => e.key.startsWith(month)).map((e) => e.value),
    ),
];

/// Los [count] meses completos anteriores a [now], como `yyyyMM`.
List<String> previousMonths(DateTime now, [int count = 12]) => [
  for (var i = count; i >= 1; i--)
    DateFormat('yyyyMM').format(DateTime(now.year, now.month - i)),
];
