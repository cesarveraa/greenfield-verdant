import 'package:material_ui/material_ui.dart';

import '../utils/risk.dart';

/// Riesgos de un área. Lo que falta se dice, no se da por "sin riesgo".
class RiskSummary extends StatelessWidget {
  const RiskSummary({
    super.key,
    this.drought,
    this.floodProbability,
    this.fireHectares,
    this.crop,
    this.cropProbability,
  });

  final Drought? drought;
  final double? floodProbability;
  final double? fireHectares;
  final String? crop;
  final double? cropProbability;

  static const _none = 'No se pudo calcular.';

  @override
  Widget build(BuildContext context) {
    final d = drought, flood = floodProbability, fire = fireHectares;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _row(
          Icons.water_drop_outlined,
          'Sequía',
          d == null
              ? _none
              : '${droughtName(d.level)} (nivel ${d.level} de 5, '
                    'confianza ${(d.confidence * 100).round()} %). '
                    '${droughtAdvice(d.level)}',
        ),
        _row(
          Icons.flood_outlined,
          'Inundación',
          flood == null
              ? _none
              : '${floodName(flood)} (${(flood * 100).round()} %). '
                    '${floodAdvice(flood)}',
        ),
        _row(
          Icons.local_fire_department_outlined,
          'Incendio',
          fire == null ? _none : '${fireName(fire)}, si hubiera un incendio.',
        ),
        if (crop != null)
          _row(
            Icons.agriculture_outlined,
            'Cultivo elegido',
            cropProbability == null
                ? crop!
                : '$crop (afinidad ${(cropProbability! * 100).round()} %)',
          ),
      ],
    );
  }

  Widget _row(IconData icon, String title, String text) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(text),
  );
}
