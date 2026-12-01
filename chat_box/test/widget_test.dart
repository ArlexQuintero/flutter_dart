import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chat_box/main.dart';

void main() {
  testWidgets('Welcome screen navigates to ChatScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NexiaApp());

    expect(find.text('Nexia AI'), findsOneWidget);
    expect(find.text('Bienvenido a Nexia AI'), findsOneWidget);
    expect(find.text('Iniciar conversación'), findsOneWidget);

    await tester.tap(find.text('Iniciar conversación'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Escribe tu pregunta...'), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(find.byIcon(Icons.send), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    expect(find.byIcon(Icons.key), findsOneWidget);
  });

  testWidgets('Empty question does not send a message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NexiaApp());

    await tester.tap(find.text('Iniciar conversación'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('Can update Gemini API key from chat screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const NexiaApp());

    await tester.tap(find.text('Iniciar conversación'));
    await tester.pumpAndSettle();

    expect(find.text('Falta configurar la API Key de Gemini.'), findsNothing);

    await tester.tap(find.byIcon(Icons.key));
    await tester.pumpAndSettle();

    expect(find.text('Configurar API Key de Gemini'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Gemini API Key'),
      'test-api-key',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Configurar API Key de Gemini'), findsNothing);
  });
}
