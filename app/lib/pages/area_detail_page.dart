import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/area.dart';
import '../services/areas.dart';
import '../utils/geometry.dart';
import '../widgets/area_summary.dart';
import '../widgets/chat_panel.dart';

class AreaDetailPage extends StatelessWidget {
  const AreaDetailPage({super.key, required this.area});

  final Area area;

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar "${area.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await deleteArea(area.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(area.name),
      actions: [
        IconButton(
          onPressed: () => _delete(context),
          tooltip: 'Eliminar',
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          height: 220,
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: area.center,
              zoom: 15,
            ),
            polygons: {area.toPolygon()},
            liteModeEnabled: true,
          ),
        ),
        const SizedBox(height: 8),
        Text('${areaHectares(area.points).toStringAsFixed(2)} hectáreas'),
        RiskSummary(
          drought: area.drought,
          floodProbability: area.floodProbability,
          fireHectares: area.fireHectares,
          crop: area.crop,
          cropProbability: area.cropProbability,
        ),
        FilledButton.icon(
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Preguntar al asistente'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Scaffold(
                appBar: AppBar(title: Text('Asistente · ${area.name}')),
                body: ChatPanel(topic: area.toAssistantContext()),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
