import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/areas.dart';
import '../services/image_models.dart';
import '../services/imgbb.dart';

class AddPlantPage extends StatefulWidget {
  const AddPlantPage({super.key});

  @override
  State<AddPlantPage> createState() => _AddPlantPageState();
}

class _AddPlantPageState extends State<AddPlantPage> {
  final _name = TextEditingController();
  File? _image;
  Label? _disease;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Ejecuta una tarea mostrando que está ocupada y avisando si falla.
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

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1600);
    if (file == null || !mounted) return;
    setState(() {
      _image = File(file.path);
      _disease = null;
    });
    await _run(() async {
      final disease = await detectDisease(_image!);
      if (mounted) setState(() => _disease = disease);
    });
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await _run(() async {
      if (_name.text.trim().isEmpty) throw 'ponle un nombre a la planta';
      final url = await uploadImage(_image!.path);
      await FirebaseFirestore.instance.collection('plants').add({
        'userId': currentUserId,
        'name': _name.text.trim(),
        'imageUrl': url,
        'disease': _disease!.name,
        'confidence': _disease!.confidence,
        'createdAt': FieldValue.serverTimestamp(),
      });
      navigator.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final disease = _disease;
    return Scaffold(
      appBar: AppBar(title: const Text('Agregar planta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nombre de la planta',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_image != null) Image.file(_image!, height: 240),
          if (disease != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                '${disease.name}\n'
                'Confianza: ${(disease.confidence * 100).round()} %',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          if (_busy) const LinearProgressIndicator(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.camera),
                icon: const Icon(Icons.photo_camera),
                label: const Text('Cámara'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library),
                label: const Text('Galería'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy || disease == null ? null : _save,
            child: const Text('Guardar planta'),
          ),
        ],
      ),
    );
  }
}
