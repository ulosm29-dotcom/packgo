import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:packgo/ekrany/formularz_wyjazdu.dart';
import 'package:packgo/komponenty/wspolne.dart';
import 'package:packgo/modele/lokalizacja.dart';
import 'package:packgo/modele/wyjazd.dart';
import 'package:packgo/pomocnicze.dart';
import 'package:packgo/uslugi/usluga_miejscowosci.dart';
import 'package:packgo/uslugi/baza_danych.dart';
import 'package:packgo/uslugi/stan_wyjazdow.dart';

class _OpoznionaBaza extends BazaDanych {
  _OpoznionaBaza() : super(factory: databaseFactoryFfi);

  final wynik = Completer<List<Wyjazd>>();

  @override
  Future<List<Wyjazd>> pobierz(String uid) => wynik.future;
}

void main() {
  const gps = Lokalizacja(
    nazwa: 'GPS (52,2297; 21,0122)',
    szerokosc: 52.229712345,
    dlugosc: 21.012234567,
  );

  test('Nazwa GPS nie zmienia dokładnych współrzędnych', () async {
    final usluga = UslugaMiejscowosci(
      klient: MockClient((zapytanie) async {
        expect(zapytanie.url.queryParameters['lat'], gps.szerokosc.toString());
        expect(zapytanie.url.queryParameters['lon'], gps.dlugosc.toString());
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'address': {'city': 'Warszawa'},
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(usluga.zamknij);
    final miejsce = await usluga.nazwijGps(gps);
    expect(miejsce.nazwa, 'Warszawa (GPS)');
    expect(miejsce.szerokosc, gps.szerokosc);
    expect(miejsce.dlugosc, gps.dlugosc);
  });

  for (final przypadek in ['offline', 'serwer', 'format', 'brak nazwy']) {
    test('GPS zachowuje współrzędne: $przypadek', () async {
      final usluga = UslugaMiejscowosci(
        klient: MockClient((_) async {
          if (przypadek == 'offline') throw const SocketException('offline');
          return http.Response(
            przypadek == 'format' ? 'nie jest JSON' : '{}',
            przypadek == 'serwer' ? 503 : 200,
          );
        }),
      );
      addTearDown(usluga.zamknij);
      expect(await usluga.nazwijGps(gps), same(gps));
    });
  }

  testWidgets('Kalendarz ma polskie miesiące i przyciski', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: motywPackGo(),
        locale: const Locale('pl'),
        supportedLocales: const [Locale('pl')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const FormularzWyjazdu(),
      ),
    );
    await tester.ensureVisible(find.text('Wybierz termin'));
    await tester.tap(find.text('Wybierz termin'));
    await tester.pumpAndSettle();
    final kontekst = tester.element(find.byType(DateRangePickerDialog));
    final lokalizacja = MaterialLocalizations.of(kontekst);
    expect(lokalizacja.formatMonthYear(DateTime(2026, 11)), 'listopad 2026');
    expect(lokalizacja.cancelButtonLabel, 'Anuluj');
    expect(lokalizacja.saveButtonLabel, 'Zapisz');
    expect(tester.takeException(), isNull);
  });

  test('Odległość ma polski separator dziesiętny', () {
    expect(formatujLiczbe(277.5), '277,5');
  });

  test(
    'Zamknięcie sesji podczas odczytu nie powiadamia usuniętego stanu',
    () async {
      final baza = _OpoznionaBaza();
      final stan = StanWyjazdow(baza, 'konto');
      final odczyt = stan.wczytaj();
      stan.dispose();
      baza.wynik.complete([]);
      await expectLater(odczyt, completes);
    },
  );
}
