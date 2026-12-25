import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../pages/add_area_page.dart';
import '../pages/crops_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/plants_page.dart';

class DrawerMenu extends StatefulWidget {
  const DrawerMenu({super.key});

  @override
  State<DrawerMenu> createState() => _DrawerMenuState();
}

class _DrawerMenuState extends State<DrawerMenu> {
  final _user = FirebaseAuth.instance.currentUser;
  late final _profile = FirebaseFirestore.instance
      .collection('users')
      .doc(_user?.uid ?? '-')
      .get();

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String title, Widget page) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (context) => page));
      },
    );

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          FutureBuilder(
            future: _profile,
            builder: (context, snapshot) {
              final data = snapshot.data?.data();
              final photo = data?['profileImage'] as String?;
              return UserAccountsDrawerHeader(
                accountName: Text(data?['name'] as String? ?? ''),
                accountEmail: Text(_user?.email ?? ''),
                currentAccountPicture: CircleAvatar(
                  foregroundImage: photo == null ? null : NetworkImage(photo),
                  child: const Icon(Icons.person, size: 40),
                ),
              );
            },
          ),
          item(Icons.insights, 'Resumen', const DashboardPage()),
          item(Icons.add_location_alt, 'Agregar área', const AddAreaPage()),
          item(Icons.local_florist, 'Mis plantas', const PlantsPage()),
          item(Icons.agriculture, 'Mis cultivos', const CropsPage()),
          ListTile(
            leading: const Icon(Icons.exit_to_app),
            title: const Text('Cerrar sesión'),
            onTap: () async {
              Navigator.of(context).popUntil((route) => route.isFirst);
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }
}
