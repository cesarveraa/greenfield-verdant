import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

/// Sube una foto a ImgBB y devuelve su dirección.
Future<String> uploadImage(String path) async {
  if (Config.imgbbKey.isEmpty) throw Exception('falta configurar IMGBB_KEY');
  final request = http.MultipartRequest(
    'POST',
    Uri.https('api.imgbb.com', '/1/upload', {'key': Config.imgbbKey}),
  )..files.add(await http.MultipartFile.fromPath('image', path));
  final response = await http.Response.fromStream(
    await request.send().timeout(const Duration(seconds: 60)),
  );
  if (response.statusCode != 200) {
    throw Exception('ImgBB respondió ${response.statusCode}');
  }
  return jsonDecode(response.body)['data']['url'] as String;
}
