import 'package:material_ui/material_ui.dart';

import '../models/area.dart';
import '../services/areas.dart';
import 'area_detail_page.dart';

/// Lista de áreas guardadas.
class AreasPage extends StatefulWidget {
  const AreasPage({super.key});

  @override
  State<AreasPage> createState() => _AreasPageState();
}

class _AreasPageState extends State<AreasPage> {
  final _areas = watchAreas();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Area>>(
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
        return const Center(child: Text('Todavía no guardaste áreas.'));
      }
      return ListView(
        children: [
          for (final area in areas)
            ListTile(
              leading: CircleAvatar(backgroundColor: area.color),
              title: Text(area.name),
              subtitle: area.crop == null ? null : Text(area.crop!),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AreaDetailPage(area: area),
                ),
              ),
            ),
        ],
      );
    },
  );
}
