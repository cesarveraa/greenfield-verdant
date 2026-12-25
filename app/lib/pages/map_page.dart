import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/area.dart';
import '../services/areas.dart';
import '../services/location.dart';
import 'area_detail_page.dart';

/// Mapa con las áreas guardadas.
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  GoogleMapController? _map;
  LatLng? _location;
  Set<Polygon> _polygons = {};
  Set<Marker> _markers = {};
  StreamSubscription<List<Area>>? _areas;

  @override
  void initState() {
    super.initState();
    _areas = watchAreas().listen(
      _show,
      onError: (Object e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudieron cargar las áreas: $e')),
        );
      },
    );
    currentLocation().then((here) {
      if (!mounted || here == null) return;
      setState(() => _location = here);
      _map?.animateCamera(CameraUpdate.newLatLngZoom(here, 15));
    });
  }

  @override
  void dispose() {
    _areas?.cancel();
    super.dispose();
  }

  Future<void> _show(List<Area> areas) async {
    void open(Area area) => Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AreaDetailPage(area: area)),
    );
    final markers = <Marker>{};
    for (final area in areas) {
      markers.addAll(await area.toMarkers(onTap: () => open(area)));
    }
    if (!mounted) return;
    setState(() {
      _markers = markers;
      _polygons = {for (final a in areas) a.toPolygon(onTap: () => open(a))};
    });
  }

  @override
  Widget build(BuildContext context) => GoogleMap(
    initialCameraPosition: CameraPosition(
      target: _location ?? defaultLocation,
      zoom: _location == null ? 5 : 15,
    ),
    myLocationEnabled: _location != null,
    zoomControlsEnabled: false,
    polygons: _polygons,
    markers: _markers,
    onMapCreated: (controller) => _map = controller,
  );
}
