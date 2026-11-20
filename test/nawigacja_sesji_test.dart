import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/main.dart';
import 'package:packgo/modele/wyjazd.dart';
import 'package:packgo/uslugi/baza_danych.dart';
import 'package:packgo/uslugi/stan_wyjazdow.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TestowaBaza extends BazaDanych {
  TestowaBaza() : super(factory: databaseFactoryFfi);
  final Map<String, List<Wyjazd>> dane = {};
  @override
  Future<List<Wyjazd>> pobierz(String uid) async => List.of(dane[uid] ?? []);
  @override
  Future<int> zapisz(Wyjazd wyjazd, String uid) async {
    dane.putIfAbsent(uid, () => []).add(wyjazd);
    return 1;
  }
}

void main() {
  testWidgets('Trasy wyjazdu dziedziczą stan sesji i znikają po zmianie UID', (
    tester,
  ) async {
    final baza = TestowaBaza();
    Widget aplikacja(String uid) => MaterialApp(
      home: SesjaWyjazdow(key: ValueKey(uid), uid: uid, baza: baza),
    );
    await tester.pumpWidget(aplikacja('konto-a'));
    await tester.pumpAndSettle();
    final stan = tester.element(find.text('Moje wyjazdy')).read<StanWyjazdow>();
    final data = DateTime.now().add(const Duration(days: 2));
    await stan.dodaj(
      Wyjazd(nazwa: 'Podróż A', cel: 'Kraków', poczatek: data, koniec: data),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Podróż A'));
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły wyjazdu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Edytuj wyjazd'));
    await tester.pumpAndSettle();
    expect(find.text('Edytuj wyjazd'), findsOneWidget);
    expect(
      tester.element(find.text('Edytuj wyjazd')).read<StanWyjazdow>(),
      same(stan),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły wyjazdu'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Otwórz listę pakowania'), 400);
    await tester.tap(find.text('Otwórz listę pakowania'));
    await tester.pumpAndSettle();
    expect(find.text('Lista pakowania'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(aplikacja('konto-b'));
    await tester.pumpAndSettle();
    expect(find.text('Moje wyjazdy'), findsOneWidget);
    expect(find.text('Podróż A'), findsNothing);
    expect(find.text('Lista pakowania'), findsNothing);
    expect(
      tester.element(find.text('Moje wyjazdy')).read<StanWyjazdow>().uid,
      'konto-b',
    );
    expect(tester.takeException(), isNull);
  });
}
