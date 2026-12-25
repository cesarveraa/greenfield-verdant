import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/areas.dart';
import '../services/image_models.dart';
import '../services/imgbb.dart';

final _crops = FirebaseFirestore.instance.collection('crops');

/// Fotos del usuario agrupadas por cultivo.
class CropsPage extends StatefulWidget {
  const CropsPage({super.key});

  @override
  State<CropsPage> createState() => _CropsPageState();
}

class _CropsPageState extends State<CropsPage> {
  final _stream = _crops.where('userId', isEqualTo: currentUserId).snapshots();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mis cultivos')),
    floatingActionButton: FloatingActionButton(
      tooltip: 'Agregar fotos',
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AddCropsPage()),
      ),
      child: const Icon(Icons.add_photo_alternate),
    ),
    body: StreamBuilder(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final docs = snapshot.data?.docs;
        if (docs == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (docs.isEmpty) {
          return const Center(child: Text('Todavía no hay fotos.'));
        }
        return ListView(
          children: [
            for (final crop in docs.map((d) => d.data())) ...[
              ListTile(title: Text(crop['name'] as String)),
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final url in List<String>.from(crop['images']))
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Image.network(
                          url,
                          width: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class AddCropsPage extends StatefulWidget {
  const AddCropsPage({super.key});

  @override
  State<AddCropsPage> createState() => _AddCropsPageState();
}

class _AddCropsPageState extends State<AddCropsPage> {
  final _photos = <({File file, Label label})>[];
  bool _busy = false;

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() => _run(() async {
    final files = await ImagePicker().pickMultiImage(maxWidth: 1600);
    for (final f in files) {
      final file = File(f.path);
      final label = await detectCrop(file);
      if (!mounted) return;
      setState(() => _photos.add((file: file, label: label)));
    }
  });

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await _run(() async {
      while (_photos.isNotEmpty) {
        final photo = _photos.first;
        final url = await uploadImage(photo.file.path);
        // Un documento por usuario y cultivo.
        await _crops.doc('${currentUserId}_${photo.label.name}').set({
          'userId': currentUserId,
          'name': photo.label.name,
          'images': FieldValue.arrayUnion([url]),
        }, SetOptions(merge: true));
        if (!mounted) return;
        setState(() => _photos.removeAt(0));
      }
      navigator.pop();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Agregar fotos de cultivos')),
    floatingActionButton: FloatingActionButton(
      tooltip: 'Elegir fotos',
      onPressed: _busy ? null : _pick,
      child: const Icon(Icons.photo_library),
    ),
    body: Column(
      children: [
        if (_busy) const LinearProgressIndicator(),
        Expanded(
          child: ListView(
            children: [
              for (final p in _photos)
                ListTile(
                  leading: Image.file(
                    p.file,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  ),
                  title: Text(p.label.name),
                  subtitle: Text(
                    'Confianza: '
                    '${(p.label.confidence * 100).round()} %',
                  ),
                  trailing: IconButton(
                    tooltip: 'Quitar',
                    icon: const Icon(Icons.close),
                    onPressed: _busy
                        ? null
                        : () => setState(() => _photos.remove(p)),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _busy || _photos.isEmpty ? null : _save,
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Guardar'),
          ),
        ),
      ],
    ),
  );
}
