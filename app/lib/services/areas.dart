import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/area.dart';

final _areas = FirebaseFirestore.instance.collection('areas');

String get currentUserId => FirebaseAuth.instance.currentUser!.uid;

/// Áreas del usuario, actualizadas en vivo.
Stream<List<Area>> watchAreas() => _areas
    .where('userId', isEqualTo: currentUserId)
    .snapshots()
    .map((s) => [for (final d in s.docs) Area.fromMap(d.id, d.data())]);

Future<void> saveArea(Area area) => _areas.add({
  ...area.toMap(),
  'userId': currentUserId,
  'createdAt': FieldValue.serverTimestamp(),
});

Future<void> deleteArea(String id) => _areas.doc(id).delete();
