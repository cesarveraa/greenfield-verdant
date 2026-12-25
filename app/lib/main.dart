import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final missing = Config.missing;
  if (missing.isEmpty) {
    await Firebase.initializeApp(options: Config.firebase);
  }
  runApp(GreenfieldApp(missing: missing));
}

class GreenfieldApp extends StatelessWidget {
  const GreenfieldApp({super.key, this.missing = const []});

  final List<String> missing;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Greenfield Verdant',
    theme: ThemeData(colorSchemeSeed: Colors.green),
    home: missing.isEmpty
        ? const _AuthGate()
        : MissingConfigPage(missing: missing),
  );
}

/// Muestra el inicio de sesión o la app según haya o no una sesión abierta.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snapshot.hasData ? const HomePage() : const LoginPage();
    },
  );
}

class MissingConfigPage extends StatelessWidget {
  const MissingConfigPage({super.key, required this.missing});

  final List<String> missing;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Falta configurar la app')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'Compila la app con --dart-define-from-file=config.json.\n\n'
        'Faltan estos datos:\n${missing.map((m) => '• $m').join('\n')}',
      ),
    ),
  );
}
