import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/area.dart';
import '../services/areas.dart';
import '../utils/risk.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _areas = watchAreas();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Resumen')),
    body: StreamBuilder<List<Area>>(
      stream: _areas,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final areas = snapshot.data;
        if (areas == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (areas.isEmpty) {
          return const Center(child: Text('No hay áreas para mostrar.'));
        }
        return DashboardView(areas: areas);
      },
    ),
  );
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.areas});

  final List<Area> areas;

  @override
  Widget build(BuildContext context) {
    final flood = areas.where((a) => isFloodRisk(a.floodProbability ?? 0));
    final fire = areas.fold(0.0, (sum, a) => sum + (a.fireHectares ?? 0));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _kpi('Áreas', '${areas.length}'),
            _kpi('Con riesgo de inundación', '${flood.length}'),
            _kpi('Podría quemarse', '${fire.toStringAsFixed(1)} ha'),
          ],
        ),
        _chart(
          context,
          'Nivel de sequía (0 a 5)',
          5,
          (a) => a.drought?.level.toDouble(),
        ),
        _chart(
          context,
          'Probabilidad de inundación (%)',
          100,
          (a) => a.floodProbability == null ? null : a.floodProbability! * 100,
        ),
        _chart(
          context,
          'Afinidad del cultivo elegido (%)',
          100,
          (a) => a.cropProbability == null ? null : a.cropProbability! * 100,
        ),
      ],
    );
  }

  Widget _kpi(String title, String value) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 22)),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );

  /// Una barra por área. Las áreas sin ese dato no se dibujan como cero.
  Widget _chart(
    BuildContext context,
    String title,
    double max,
    double? Function(Area) valueOf,
  ) {
    final withData = [
      for (final a in areas)
        if (valueOf(a) != null) (area: a, value: valueOf(a)!),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (withData.isEmpty)
          const Text('Sin datos.')
        else
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: max,
                borderData: FlBorderData(show: false),
                barGroups: [
                  for (final (i, d) in withData.indexed)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: d.value,
                          width: 16,
                          color: d.area.color,
                        ),
                      ],
                    ),
                ],
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 36),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          withData[value.toInt()].area.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
