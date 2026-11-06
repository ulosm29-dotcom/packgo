import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../modele/lokalizacja.dart';

// Usługa odpowiedzialna za wyszukiwanie miejscowości
// za pomocą Open-Meteo Geocoding API.

class UslugaMiejscowosci {

  // Funkcja wyszukuje miejscowości na podstawie nazwy.
  Future<List<Lokalizacja>> wyszukajMiejscowosci(String nazwa) async {

    // Usuwamy zbędne spacje.
    final szukanaNazwa = nazwa.trim();

    // Nie wysyłamy zapytań dla zbyt krótkich nazw.
    if (szukanaNazwa.length < 2) {
      return [];
    }

    // Przygotowujemy adres zapytania do API.
    final adres = Uri.https(
      'geocoding-api.open-meteo.com',
      '/v1/search',
      {
        'name': szukanaNazwa,
        'count': '5',
        'language': 'pl',
        'format': 'json',
      },
    );

    try {

      // Wysyłamy zapytanie do internetu.
      // Maksymalny czas oczekiwania: 10 sekund.
      final odpowiedz = await http
          .get(adres)
          .timeout(const Duration(seconds: 10));

      // Sprawdzamy odpowiedź serwera.
      if (odpowiedz.statusCode != 200) {
        throw Exception(
          'Nie udało się pobrać miejscowości.',
        );
      }

      // Zamieniamy odpowiedź JSON na dane Dart.
      final dane = jsonDecode(
        utf8.decode(odpowiedz.bodyBytes),
      ) as Map<String, dynamic>;

      // API może nie znaleźć żadnej miejscowości.
      final wyniki = dane['results'];

      if (wyniki == null) {
        return [];
      }

      // Zamieniamy wyniki API na nasze modele Lokalizacja.
      return (wyniki as List).map((element) {

        final miejsce = element as Map<String, dynamic>;

        final miasto = miejsce['name'] as String;
        final kraj = miejsce['country'] as String? ?? '';

        return Lokalizacja(
          nazwa: '$miasto, $kraj',
          szerokosc: (miejsce['latitude'] as num).toDouble(),
          dlugosc: (miejsce['longitude'] as num).toDouble(),
        );

      }).toList();

    } on SocketException {

      // Brak dostępu do sieci.
      throw Exception('Brak połączenia z internetem.');

    } on TimeoutException {

      // Serwer nie odpowiedział w wyznaczonym czasie.
      throw Exception(
        'Przekroczono czas oczekiwania na odpowiedź.',
      );
    }
  }
}