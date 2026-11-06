import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:packgo/modele/lokalizacja.dart';
import 'package:packgo/uslugi/blad_api.dart';
import 'package:packgo/uslugi/usluga_miejscowosci.dart';
import 'package:packgo/uslugi/usluga_pogodowa.dart';

void main() {
  test('Wyszukiwanie miejscowosci: poprawna odpowiedz API', () async {
    final klient = MockClient((zapytanie) async {
      expect(zapytanie.url.host, 'geocoding-api.open-meteo.com');
      return http.Response(jsonEncode({
        'results': [
          {
            'name': 'Warszawa',
            'country': 'Polska',
            'latitude': 52.23,
            'longitude': 21.01,
          },
        ],
      }), 200);
    });
    final usluga = UslugaMiejscowosci(klient: klient);
    final znalezione = await usluga.wyszukajMiejscowosci('Warszawa');
    expect(znalezione, hasLength(1));
    expect(znalezione.single.szerokosc, 52.23);
    expect(znalezione.single.nazwa, contains('Warszawa'));
    usluga.zamknij();
  });

  test('Wyszukiwanie miejscowosci: brak wynikow', () async {
    final usluga = UslugaMiejscowosci(
      klient: MockClient((_) async => http.Response('{}', 200)),
    );
    expect(await usluga.wyszukajMiejscowosci('WymyslonaNazwa'), isEmpty);
    usluga.zamknij();
  });

  test('Wyszukiwanie miejscowosci: brak internetu', () async {
    final usluga = UslugaMiejscowosci(
      klient: MockClient((_) async => throw const SocketException('offline')),
    );
    expect(
      () => usluga.wyszukajMiejscowosci('Warszawa'),
      throwsA(isA<BladPolaczenia>()),
    );
    usluga.zamknij();
  });

  test('Pogoda: odczyt prawdziwego formatu danych dziennych', () async {
    final dzis = DateTime.now();
    final data = '${dzis.year}-${dzis.month.toString().padLeft(2, '0')}'
        '-${dzis.day.toString().padLeft(2, '0')}';
    final klient = MockClient((zapytanie) async {
      expect(zapytanie.url.host, 'api.open-meteo.com');
      expect(zapytanie.url.queryParameters['forecast_days'], '16');
      return http.Response(jsonEncode({
        'daily': {
          'time': [data],
          'temperature_2m_min': [1.5],
          'temperature_2m_max': [8.5],
          'precipitation_probability_max': [60],
          'wind_speed_10m_max': [21.3],
        },
      }), 200);
    });
    final usluga = UslugaPogodowa(klient: klient);
    final prognoza = await usluga.pobierzPrognoze(
      lokalizacja: const Lokalizacja(
        nazwa: 'Warszawa', szerokosc: 52.23, dlugosc: 21.01,
      ),
      dataPoczatkowa: dzis,
      dataKoncowa: dzis,
    );
    expect(prognoza, hasLength(1));
    expect(prognoza.single.temperaturaMax, 8.5);
    expect(prognoza.single.ryzykoOpadow, 60);
    usluga.zamknij();
  });

  test('Pogoda: wyjazd za 3 miesiace nie wywoluje API', () async {
    final usluga = UslugaPogodowa(
      klient: MockClient((_) async => throw StateError('API nie powinno byc wywolane')),
    );
    final data = DateTime.now().add(const Duration(days: 90));
    final prognoza = await usluga.pobierzPrognoze(
      lokalizacja: const Lokalizacja(
        nazwa: 'Warszawa', szerokosc: 52.23, dlugosc: 21.01,
      ),
      dataPoczatkowa: data,
      dataKoncowa: data.add(const Duration(days: 5)),
    );
    expect(prognoza, isEmpty);
    usluga.zamknij();
  });
}
