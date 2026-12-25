import 'package:firebase_core/firebase_core.dart';

/// Configuración que se pasa al compilar con
/// `--dart-define-from-file=config.json` (ver `config.example.json`).
///
/// Todo lo que va aquí termina dentro del APK y se puede extraer. Por eso la
/// clave del modelo de lenguaje no está en la app, sino en el servidor
/// `asistente/`.
class Config {
  static const apiUrl = String.fromEnvironment('API_URL');
  static const assistantUrl = String.fromEnvironment('ASSISTANT_URL');
  static const firmsKey = String.fromEnvironment('FIRMS_MAP_KEY');
  static const imgbbKey = String.fromEnvironment('IMGBB_KEY');

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// Datos sin los que la app no puede arrancar.
  static List<String> get missing => [
    if (_apiKey.isEmpty) 'FIREBASE_API_KEY',
    if (_appId.isEmpty) 'FIREBASE_APP_ID',
    if (_senderId.isEmpty) 'FIREBASE_SENDER_ID',
    if (_projectId.isEmpty) 'FIREBASE_PROJECT_ID',
  ];

  static const firebase = FirebaseOptions(
    apiKey: _apiKey,
    appId: _appId,
    messagingSenderId: _senderId,
    projectId: _projectId,
  );
}
