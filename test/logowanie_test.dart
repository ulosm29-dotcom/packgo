import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/ekrany/logowanie.dart';
import 'package:packgo/uslugi/stan_uwierzytelnienia.dart';
import 'package:provider/provider.dart';

class FalszyweAuth implements FirebaseAuth {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Formularz sprawdza e-mail i haslo', (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => StanUwierzytelnienia(FalszyweAuth()),
      child: const MaterialApp(home: EkranLogowania()),
    ));
    await tester.tap(find.widgetWithText(FilledButton, 'Zaloguj się'));
    await tester.pump();
    expect(find.text('Podaj poprawny adres e-mail.'), findsOneWidget);
    expect(find.text('Hasło musi mieć co najmniej 6 znaków.'), findsOneWidget);
    await tester.tap(find.text('Nie masz konta? Zarejestruj się'));
    await tester.pump();
    expect(find.text('Utwórz konto'), findsOneWidget);
  });
}
