import 'package:conecta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra y filtra categorías', (tester) async {
    await tester.pumpWidget(ConectaApp(
      loadCategories: () async => ['Electricidad', 'Limpieza'],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Electricidad'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'limp');
    await tester.pump();
    expect(find.text('Electricidad'), findsNothing);
    expect(find.text('Limpieza'), findsOneWidget);
  });

  testWidgets('avisa si falta la configuración', (tester) async {
    await tester.pumpWidget(const ConectaApp());
    expect(find.text('Falta configurar la conexión con Supabase.'), findsOneWidget);
  });
}
