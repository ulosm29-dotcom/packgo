import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/ekrany/porownanie_pogody.dart';
import 'package:packgo/modele/wyjazd.dart';

void main() {
  testWidgets('Brak współrzędnych pokazuje komunikat', (tester) async {
    final data = DateTime.now().add(const Duration(days: 2));
    await tester.pumpWidget(
      MaterialApp(
        home: PorownaniePogody(
          wyjazd: Wyjazd(
            nazwa: 'Wyjazd',
            cel: 'Wieś',
            poczatek: data,
            koniec: data,
          ),
        ),
      ),
    );
    expect(
      find.text('Ten wyjazd nie ma zapisanych współrzędnych celu.'),
      findsOneWidget,
    );
    expect(find.text('Szukaj miejscowości'), findsNothing);
  });
}
