import 'package:conecta/data/directory.dart';
import 'package:conecta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra y filtra categorías', (tester) async {
    await tester.pumpWidget(ConectaApp(
      loadCategories: () async =>
          const [Category(1, 'Electricidad', 'electricista'), Category(2, 'Limpieza')],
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

  testWidgets('busca un oficio y muestra al profesional', (tester) async {
    int? asked;
    await tester.pumpWidget(ConectaApp(
      loadCategories: () async => const [Category(1, 'Electricidad', 'electricista')],
      search: (categoryId, query) async {
        asked = categoryId;
        return const [Provider(name: 'Persona de Prueba', headline: 'Electricista')];
      },
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'electricista');
    await tester.pump();
    await tester.tap(find.text('Electricidad'));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.text('Electricista · Persona de Prueba'), findsOneWidget);
  });
}
