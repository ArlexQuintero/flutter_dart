import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snake/main.dart';

void main() {
  testWidgets('Permite elegir velocidad hasta x3 en bienvenida y ver Top 5',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SnakeApp());

    // Verifica pantalla de bienvenida, tema y selector de velocidad hasta x3
    expect(find.text('Snake Evolution'), findsOneWidget);
    expect(find.text('x1'), findsOneWidget);
    expect(find.text('x3'), findsOneWidget);

    await tester.tap(find.text('Azul'));
    await tester.pump();
    await tester.tap(find.text('x3'));
    await tester.pump();

    // Abre la tabla de récords (Top 5)
    await tester.tap(find.text('Tabla de Récords (Top 5)'));
    await tester.pumpAndSettle();
    expect(find.text('Tabla de Récords (Top 5)'), findsWidgets);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();

    // Inicia la partida: el selector de velocidad ya no debe mostrarse en juego
    await tester.tap(find.text('Comenzar'));
    await tester.pump();

    expect(find.text('Puntos'), findsOneWidget);
    expect(find.text('Récord'), findsOneWidget);
    expect(find.text('x3 · Nv.1'), findsOneWidget);
    expect(find.text('x1'), findsNothing);
    expect(find.byIcon(Icons.apple_rounded), findsOneWidget);

    // Pausa y reanuda la partida
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    expect(find.text('PAUSA'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    expect(find.text('PAUSA'), findsNothing);
  });

  testWidgets('Al morir permite cambiar velocidad antes de reintentar',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SnakeApp());
    await tester.tap(find.text('Comenzar'));
    await tester.pump();

    // Avanza suficiente tiempo para chocar con el borde derecho
    await tester.pump(const Duration(milliseconds: 250 * 12));

    expect(find.text('¡GAME OVER!'), findsOneWidget);
    expect(find.text('x2'), findsOneWidget);
    expect(find.text('x3'), findsOneWidget);

    // Cambia la velocidad a x2 antes de reintentar
    await tester.tap(find.text('x2'));
    await tester.pump();

    await tester.tap(find.text('Jugar nuevamente'));
    await tester.pump();

    expect(find.text('¡GAME OVER!'), findsNothing);
    expect(find.text('x2 · Nv.1'), findsOneWidget);
  });
}
