import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/imgbb.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  File? _photo;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
    );
    if (file != null && mounted) setState(() => _photo = File(file.path));
  }

  Future<void> _signUp() async {
    final name = _name.text.trim(), email = _email.text.trim();
    if (name.isEmpty || email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Completa todos los campos.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    try {
      final photoUrl = _photo == null ? null : await uploadImage(_photo!.path);
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email,
            password: _password.text,
          );
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({'name': name, 'email': email, 'profileImage': photoUrl});
      navigator.popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(
          () => _error = switch (e.code) {
            'email-already-in-use' => 'Ese correo ya tiene una cuenta.',
            'weak-password' =>
              'La contraseña debe tener al menos 6 caracteres.',
            'invalid-email' => 'El correo no es válido.',
            _ => 'No se pudo crear la cuenta (${e.code}).',
          },
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo completar: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration field(String label) =>
        InputDecoration(labelText: label, border: const OutlineInputBorder());
    return Scaffold(
      appBar: AppBar(title: const Text('Crear una cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickPhoto,
                child: CircleAvatar(
                  radius: 50,
                  foregroundImage: _photo == null ? null : FileImage(_photo!),
                  child: const Icon(Icons.add_a_photo, size: 30),
                ),
              ),
            ),
            TextField(controller: _name, decoration: field('Nombre completo')),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: field('Correo electrónico'),
            ),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: field('Contraseña'),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _loading ? null : _signUp,
              child: const Text('Registrarse'),
            ),
          ],
        ),
      ),
    );
  }
}
