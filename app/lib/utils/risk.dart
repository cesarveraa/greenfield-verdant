/// Interpretación de lo que devuelven los modelos. Los resultados se guardan
/// como números y solo se convierten en texto aquí.
library;

/// Nivel de sequía de 0 (sin sequía) a 5 (excepcional), con la probabilidad
/// que el modelo le da a ese nivel.
class Drought {
  const Drought(this.level, this.confidence);

  final int level;
  final double confidence;
}

/// Toma la clase más probable de la respuesta `{"0": 0.1, "1": 0.6, ...}`.
Drought parseDrought(Map<String, dynamic> probabilities) {
  if (probabilities.isEmpty) {
    throw const FormatException('Respuesta de sequía vacía');
  }
  final best = probabilities.entries
      .map((e) => MapEntry(int.parse(e.key), (e.value as num).toDouble()))
      .reduce((a, b) => a.value >= b.value ? a : b);
  return Drought(best.key, best.value);
}

const _droughtNames = [
  'Sin sequía',
  'Anormalmente seco',
  'Sequía moderada',
  'Sequía severa',
  'Sequía extrema',
  'Sequía excepcional',
];

const _droughtAdvice = [
  'Mantén el riego habitual.',
  'Vigila más seguido la humedad del suelo.',
  'Ajusta el riego y evita el uso innecesario de agua.',
  'Prioriza los cultivos más importantes.',
  'Aplica medidas de conservación de agua.',
  'Toma medidas de emergencia para proteger los cultivos.',
];

String droughtName(int level) => _droughtNames[level.clamp(0, 5)];
String droughtAdvice(int level) => _droughtAdvice[level.clamp(0, 5)];

/// El modelo de inundación devuelve una probabilidad entre 0 y 1.
bool isFloodRisk(double probability) => probability > 0.5;

String floodName(double probability) => isFloodRisk(probability)
    ? 'Alto riesgo de inundación'
    : 'Bajo riesgo de inundación';

String floodAdvice(double probability) => isFloodRisk(probability)
    ? 'Protege los cultivos y revisa los sistemas de drenaje.'
    : 'Mantén las prácticas habituales.';

/// El modelo de incendio estima hectáreas quemadas si hubiera un incendio; no
/// dice qué tan probable es. Puede dar valores negativos, que no tienen sentido.
double normalizeFireArea(double modelOutput) =>
    modelOutput < 0 ? 0 : modelOutput;

String fireName(double hectares) =>
    'Área que podría quemarse: ${hectares.toStringAsFixed(1)} ha';
