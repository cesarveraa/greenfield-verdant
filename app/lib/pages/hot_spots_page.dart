import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../services/firms.dart';
import '../services/location.dart';
import '../utils/geometry.dart';

/// Se toca un punto y se muestran los focos detectados alrededor.
class HotSpotsPage extends StatefulWidget {
  const HotSpotsPage({super.key});

  @override
  State<HotSpotsPage> createState() => _HotSpotsPageState();
}

class _HotSpotsPageState extends State<HotSpotsPage> {
  static const _radiusKm = 15.0;

  BitmapDescriptor? _fireIcon;
  BitmapDescriptor? _heatIcon;
  LatLng? _selected;
  List<HotSpot> _spots = [];
  bool _loading = false;
  String _status = 'Toca el mapa para buscar focos en 15 km a la redonda.';

  @override
  void initState() {
    super.initState();
    _loadIcons();
  }

  Future<void> _loadIcons() async {
    final fire = await iconMarker(Icons.local_fire_department, Colors.red);
    final heat = await iconMarker(Icons.wb_sunny, Colors.orange);
    if (!mounted) return;
    setState(() {
      _fireIcon = fire;
      _heatIcon = heat;
    });
  }

  Future<void> _search(LatLng point) async {
    setState(() {
      _selected = point;
      _spots = [];
      _loading = true;
      _status = 'Buscando…';
    });
    List<HotSpot> spots = [];
    String status;
    try {
      spots = await fetchHotSpots(point, radiusKm: _radiusKm);
      status = spots.isEmpty
          ? 'Sin focos detectados en los últimos dos días.'
          : '${spots.length} focos en los últimos dos días.';
    } catch (e) {
      status = 'No se pudo consultar: $e';
    }
    // Si se tocó otro punto mientras tanto, esta respuesta ya no sirve.
    if (!mounted || _selected != point) return;
    setState(() {
      _spots = spots;
      _status = status;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      GoogleMap(
        initialCameraPosition: const CameraPosition(
          target: defaultLocation,
          zoom: 5,
        ),
        mapType: MapType.hybrid,
        onTap: _search,
        circles: {
          if (_selected != null)
            Circle(
              circleId: const CircleId('radio'),
              center: _selected!,
              radius: _radiusKm * 1000,
              strokeColor: Colors.blueAccent,
              strokeWidth: 2,
              fillColor: Colors.blueAccent.withValues(alpha: 0.2),
            ),
        },
        markers: {
          for (final (i, s) in _spots.indexed)
            Marker(
              markerId: MarkerId('$i'),
              position: s.position,
              icon:
                  (s.isLikelyFire ? _fireIcon : _heatIcon) ??
                  BitmapDescriptor.defaultMarker,
              infoWindow: InfoWindow(
                title: s.isLikelyFire ? 'Posible incendio' : 'Foco de calor',
                snippet: '${s.detectedAt} · ${s.frp} MW',
              ),
            ),
        },
      ),
      Positioned(
        top: 8,
        left: 8,
        right: 8,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Text(_status),
                if (_loading) const LinearProgressIndicator(),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 4,
                  children: [
                    Icon(Icons.local_fire_department, color: Colors.red),
                    Text('Posible incendio'),
                    SizedBox(width: 12),
                    Icon(Icons.wb_sunny, color: Colors.orange),
                    Text('Foco de calor'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
