import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../services/location.dart';
import '../utils/geometry.dart';
import 'save_area_page.dart';

/// Se toca el mapa para marcar los vértices; tocar un vértice lo quita.
class AddAreaPage extends StatefulWidget {
  const AddAreaPage({super.key});

  @override
  State<AddAreaPage> createState() => _AddAreaPageState();
}

class _AddAreaPageState extends State<AddAreaPage> {
  List<LatLng> _points = [];
  GoogleMapController? _map;
  BitmapDescriptor _icon = BitmapDescriptor.defaultMarker;

  @override
  void initState() {
    super.initState();
    dotMarker(Colors.red).then((icon) {
      if (mounted) setState(() => _icon = icon);
    });
    currentLocation().then((here) {
      if (mounted && here != null) {
        _map?.animateCamera(CameraUpdate.newLatLngZoom(here, 15));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Agregar área'),
      actions: [
        IconButton(
          tooltip: 'Continuar',
          icon: const Icon(Icons.check),
          onPressed: _points.length < 3
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SaveAreaPage(points: _points),
                  ),
                ),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            _points.length < 3
                ? 'Toca el mapa para marcar al menos 3 puntos.'
                : '${areaHectares(_points).toStringAsFixed(2)} hectáreas',
          ),
        ),
        Expanded(
          child: GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: defaultLocation,
              zoom: 5,
            ),
            onMapCreated: (controller) => _map = controller,
            onTap: (p) =>
                setState(() => _points = sortAroundCenter([..._points, p])),
            markers: {
              for (final p in _points)
                Marker(
                  markerId: MarkerId('$p'),
                  position: p,
                  icon: _icon,
                  onTap: () => setState(
                    () => _points = sortAroundCenter(
                      _points.where((q) => q != p).toList(),
                    ),
                  ),
                ),
            },
            polygons: {
              if (_points.length > 2)
                Polygon(
                  polygonId: const PolygonId('nueva'),
                  points: _points,
                  strokeWidth: 3,
                  fillColor: Colors.blue.withValues(alpha: 0.3),
                ),
            },
          ),
        ),
      ],
    ),
  );
}
