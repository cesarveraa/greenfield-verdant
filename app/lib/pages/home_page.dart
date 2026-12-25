import 'package:material_ui/material_ui.dart';

import '../widgets/drawer_menu.dart';
import 'areas_page.dart';
import 'hot_spots_page.dart';
import 'map_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Greenfield')),
    drawer: const DrawerMenu(),
    body: const [MapPage(), AreasPage(), HotSpotsPage()][_index],
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.map), label: 'Mapa'),
        NavigationDestination(icon: Icon(Icons.bookmark), label: 'Guardados'),
        NavigationDestination(
          icon: Icon(Icons.local_fire_department),
          label: 'Focos de calor',
        ),
      ],
    ),
  );
}
