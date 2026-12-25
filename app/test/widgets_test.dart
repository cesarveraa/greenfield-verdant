import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:greenfield_verdant/main.dart';
import 'package:greenfield_verdant/models/area.dart';
import 'package:greenfield_verdant/pages/dashboard_page.dart';
import 'package:greenfield_verdant/utils/risk.dart';
import 'package:greenfield_verdant/widgets/area_summary.dart';
import 'package:greenfield_verdant/widgets/chat_panel.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('sin configurar, explica qué falta', (tester) async {
    await tester.pumpWidget(const GreenfieldApp(missing: ['FIREBASE_APP_ID']));
    expect(find.textContaining('FIREBASE_APP_ID'), findsOneWidget);
  });

  testWidgets('un dato que falta no se muestra como "sin riesgo"', (
    tester,
  ) async {
    await tester.pumpWidget(app(const RiskSummary(floodProbability: 0.9)));
    expect(find.textContaining('Alto riesgo de inundación'), findsOneWidget);
    expect(find.text('No se pudo calcular.'), findsNWidgets(2));
  });

  testWidgets('el resumen cuenta las áreas con riesgo', (tester) async {
    Area area(String name, double flood) => Area(
      name: name,
      color: Colors.green,
      points: const [LatLng(0, 0), LatLng(0, 1), LatLng(1, 1)],
      drought: const Drought(2, 0.5),
      floodProbability: flood,
      fireHectares: 1.5,
    );
    await tester.pumpWidget(
      app(DashboardView(areas: [area('Norte', 0.9), area('Sur', 0.1)])),
    );
    expect(find.text('3.0 ha'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('si el asistente falla, la pregunta no se pierde', (
    tester,
  ) async {
    await tester.pumpWidget(app(const ChatPanel(topic: 'Área: Lote 1')));
    await tester.enterText(find.byType(TextField), '¿Qué siembro?');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudo consultar'), findsOneWidget);
    expect(find.widgetWithText(TextField, '¿Qué siembro?'), findsOneWidget);
  });
}
