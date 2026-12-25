import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/area.dart';
import '../services/areas.dart';
import '../services/predictions.dart';
import '../utils/geometry.dart';
import '../widgets/area_summary.dart';

/// Calcula los riesgos del área dibujada y la guarda.
class SaveAreaPage extends StatefulWidget {
  const SaveAreaPage({super.key, required this.points});

  final List<LatLng> points;

  @override
  State<SaveAreaPage> createState() => _SaveAreaPageState();
}

class _SaveAreaPageState extends State<SaveAreaPage> {
  static const _colors = <Color>[
    Colors.blue, Colors.green, Colors.orange, Colors.red, //
    Colors.purple, Colors.brown, Colors.teal,
  ];

  final _name = TextEditingController();
  Color _color = Colors.blue;
  String? _crop;
  Predictions? _result;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _predict();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _predict() async {
    setState(() => _error = null);
    try {
      final c = centroid(widget.points);
      final result = await PredictionService().predict(c.latitude, c.longitude);
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'No se pudieron obtener los datos: $e');
      }
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Area _area(Predictions r) => Area(
    name: _name.text.trim(),
    color: _color,
    points: widget.points,
    drought: r.drought,
    floodProbability: r.floodProbability,
    fireHectares: r.fireHectares,
    crop: _crop,
    cropProbability: r.crops[_crop],
  );

  Future<void> _save(Predictions result) async {
    if (_name.text.trim().isEmpty) {
      _message('Ponle un nombre al área.');
      return;
    }
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      await saveArea(_area(result));
      navigator.popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _message('No se pudo guardar: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Guardar área')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 220,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: centroid(widget.points),
                zoom: 15,
              ),
              polygons: {
                Area(
                  name: '',
                  color: _color,
                  points: widget.points,
                ).toPolygon(),
              },
              liteModeEnabled: true,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nombre del área',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Color del área'),
          Wrap(
            children: [
              for (final color in _colors)
                IconButton(
                  isSelected: color == _color,
                  onPressed: () => setState(() => _color = color),
                  icon: Icon(Icons.circle, color: color),
                  selectedIcon: Icon(Icons.check_circle, color: color),
                ),
            ],
          ),
          if (_error != null) ...[
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(onPressed: _predict, child: const Text('Reintentar')),
          ] else if (result == null) ...[
            const LinearProgressIndicator(),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Obteniendo datos satelitales de la NASA…',
                textAlign: TextAlign.center,
              ),
            ),
          ] else ...[
            RiskSummary(
              drought: result.drought,
              floodProbability: result.floodProbability,
              fireHectares: result.fireHectares,
            ),
            for (final e in result.errors)
              Text(
                e,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (result.crops.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _crop,
                decoration: const InputDecoration(
                  labelText: 'Cultivo (ordenados por afinidad)',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final e in result.crops.entries)
                    DropdownMenuItem(
                      value: e.key,
                      child: Text(
                        '${e.key} · ${(e.value * 100).toStringAsFixed(1)} %',
                      ),
                    ),
                ],
                onChanged: (crop) => setState(() => _crop = crop),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : () => _save(result),
              child: const Text('Guardar área'),
            ),
          ],
        ],
      ),
    );
  }
}
