import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' show WidgetTester, expect, find, findsNWidgets, findsOneWidget, testWidgets;
import 'package:gestionepensione/main.dart';

void main() {
  testWidgets('Simulatore Pensione mostra risultato iniziale 0', (WidgetTester tester) async {
    // Carica il widget principale
    await tester.pumpWidget(const MyApp());

    // Aspetta che eventuali rebuild siano completati
    await tester.pumpAndSettle();

    // Controlla se la schermata principale è presente
    expect(find.byType(SimulatorScreen), findsOneWidget);

    // Controlla se il testo del risultato iniziale è presente
    expect(find.text("€ 0.00 / mese"), findsOneWidget);

    // Controlla che i TextField esistano
    expect(find.byType(TextField), findsNWidgets(3));

    // Controlla il DropdownButton per tipo lavoro
    expect(find.byType(DropdownButton<String>), findsOneWidget);

    // Controlla il pulsante Calcola e Salva
    expect(find.widgetWithText(ElevatedButton, "Calcola e Salva"), findsOneWidget);
  });
}

class SimulatorScreen {
}