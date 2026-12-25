import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Resultado de un clasificador de imágenes.
typedef Label = ({String name, double confidence});

/// Este modelo espera los colores de 0 a 255 (normaliza por dentro).
Future<Label> detectDisease(File image) =>
    _classify('plant_disease.tflite', diseaseLabels, image, scale: 1);

/// Este espera los colores de 0 a 1.
Future<Label> detectCrop(File image) =>
    _classify('crop_classification.tflite', cropLabels, image, scale: 1 / 255);

Future<Label> _classify(
  String model,
  List<String> labels,
  File file, {
  required double scale,
}) async {
  final interpreter = await Interpreter.fromAsset('assets/models/$model');
  try {
    final shape = interpreter.getInputTensor(0).shape; // [1, alto, ancho, 3]
    final input = await compute(preprocess, (
      await file.readAsBytes(),
      shape[1],
      shape[2],
      scale,
    ));
    final output = [List.filled(labels.length, 0.0)];
    interpreter.run(input.reshape(shape), output);
    return bestLabel(output[0], labels);
  } finally {
    interpreter.close();
  }
}

Label bestLabel(List<double> scores, List<String> labels) {
  var best = 0;
  for (var i = 1; i < scores.length; i++) {
    if (scores[i] > scores[best]) best = i;
  }
  return (name: labels[best], confidence: scores[best]);
}

/// Redimensiona la foto y multiplica cada color (0-255) por la escala.
Float32List preprocess((Uint8List, int, int, double) args) {
  final (bytes, height, width, scale) = args;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw Exception('no se pudo leer la imagen');
  final resized = img.copyResize(
    img.bakeOrientation(decoded),
    width: width,
    height: height,
  );
  final values = Float32List(height * width * 3);
  var i = 0;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final p = resized.getPixel(x, y);
      values[i++] = p.r * scale;
      values[i++] = p.g * scale;
      values[i++] = p.b * scale;
    }
  }
  return values;
}

const cropLabels = ['Yute', 'Maíz', 'Arroz', 'Caña de azúcar', 'Trigo'];

const diseaseLabels = [
  'Manzana costra del manzano',
  'Manzana pudrición negra',
  'Manzana roya del manzano de los cedros',
  'Manzana saludable',
  'Arándano saludable',
  'Cereza (incluyendo ácida) oídio',
  'Cereza (incluyendo ácida) saludable',
  'Maíz (mazorca) mancha foliar de Cercospora y mancha gris de la hoja',
  'Maíz (mazorca) roya común',
  'Maíz (mazorca) tizón foliar del norte',
  'Maíz (mazorca) saludable',
  'Uva pudrición negra',
  'Uva Esca (manchas negras)',
  'Uva tizón foliar (mancha foliar de Isariopsis)',
  'Uva saludable',
  'Naranja Huanglongbing (enverdecimiento de los cítricos)',
  'Durazno mancha bacteriana',
  'Durazno saludable',
  'Pimiento morrón mancha bacteriana',
  'Pimiento morrón saludable',
  'Papa tizón temprano',
  'Papa tizón tardío',
  'Papa saludable',
  'Frambuesa saludable',
  'Soya saludable',
  'Calabaza oídio',
  'Fresa quemadura de las hojas',
  'Fresa saludable',
  'Tomate mancha bacteriana',
  'Tomate tizón temprano',
  'Tomate tizón tardío',
  'Tomate moho de las hojas',
  'Tomate mancha foliar de Septoria',
  'Tomate ácaros araña (araña roja de dos manchas)',
  'Tomate mancha objetivo',
  'Tomate virus del enrollamiento amarillo de la hoja',
  'Tomate virus del mosaico del tomate',
  'Tomate saludable',
];
