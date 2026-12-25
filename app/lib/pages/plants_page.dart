import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../services/areas.dart';
import '../widgets/chat_panel.dart';
import 'add_plant_page.dart';

class PlantsPage extends StatefulWidget {
  const PlantsPage({super.key});

  @override
  State<PlantsPage> createState() => _PlantsPageState();
}

class _PlantsPageState extends State<PlantsPage> {
  final _plants = FirebaseFirestore.instance
      .collection('plants')
      .where('userId', isEqualTo: currentUserId)
      .snapshots();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mis plantas')),
    floatingActionButton: FloatingActionButton(
      tooltip: 'Agregar planta',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AddPlantPage()),
      ),
      child: const Icon(Icons.add),
    ),
    body: StreamBuilder(
      stream: _plants,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final docs = snapshot.data?.docs;
        if (docs == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (docs.isEmpty) {
          return const Center(child: Text('No hay plantas registradas.'));
        }
        return ListView(
          children: [
            for (final plant in docs.map((d) => d.data()))
              ListTile(
                leading: Image.network(
                  plant['imageUrl'] as String,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                ),
                title: Text(plant['name'] as String),
                subtitle: Text(plant['disease'] as String),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlantDetailPage(plant: plant),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class PlantDetailPage extends StatelessWidget {
  const PlantDetailPage({super.key, required this.plant});

  final Map<String, dynamic> plant;

  @override
  Widget build(BuildContext context) {
    final confidence = ((plant['confidence'] as num) * 100).round();
    final state = '${plant['disease']} (confianza $confidence %)';
    return Scaffold(
      appBar: AppBar(title: Text(plant['name'] as String)),
      body: Column(
        children: [
          Image.network(
            plant['imageUrl'] as String,
            height: 180,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
          ),
          Padding(padding: const EdgeInsets.all(8), child: Text(state)),
          const Divider(height: 1),
          Expanded(
            child: ChatPanel(
              topic:
                  'Planta: ${plant['name']}\n'
                  'Estado según el modelo de imágenes: $state',
            ),
          ),
        ],
      ),
    );
  }
}
