import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../modele/lokalizacja.dart';
import '../modele/pogoda.dart';

// Usługa odpowiedzialna za pobieranie prognozy
// pogody z Open-Meteo API.

class UslugaPogodowa {

  // Funkcja pobiera prognozę dla wybranej lokalizacji
  // i określonego terminu podróży.

  Future<List<Pogoda>> pobierzPrognoze({
    required Lokalizacja lokalizacja,
    required DateTime dataPoczatkowa,
    required DateTime dataKoncowa,
  }) async {

    // Zamieniamy daty na format RRRR-MM-DD.
    final poczatek = _formatujDate(dataPoczatkowa);
    final koniec = _formatujDate(dataKoncowa);

    // Sprawdzamy poprawność terminu.
    if (poczatek.compareTo(koniec) > 0) {
      throw Exception('Nieprawidłowy termin podróży.');
    }

    // Open-Meteo udostępnia prognozę maksymalnie
    // na 16 dni, licząc od dnia dzisiejszego.

    final dzisiaj = DateTime.now();

    final ostatniDzienPrognozy =
        dzisiaj.add(const Duration(days: 15));

    // Jeśli cały wyjazd jest poza dostępną prognozą,
    // zwracamy pustą listę, bez wysyłania zapytania.

    if (poczatek.compareTo(
          _formatujDate(ostatniDzienPrognozy),
        ) > 0 ||
        koniec.compareTo(_formatujDate(dzisiaj)) < 0) {
      return [];
    }

    // Przygotowujemy adres API.
    final adres = Uri.https(
      'api.open-meteo.com',
      '/v1/forecast',
      {
        'latitude': lokalizacja.szerokosc.toString(),
        'longitude': lokalizacja.dlugosc.toString(),

        // Dane, które chcemy pobrać.
        'daily':
            'temperature_2m_min,'
            'temperature_2m_max,'
            'precipitation_probability_max,'
            'wind_speed_10m_max',

        // Strefa czasowa miejsca docelowego.
        'timezone': 'auto',

        // Maksymalny dostępny zakres prognozy.
        'forecast_days': '16',
      },
    );

    try {

      // Wysyłamy zapytanie do API.
      final odpowiedz = await http
          .get(adres)
          .timeout(const Duration(seconds: 10));

      // Sprawdzamy odpowiedź serwera.
      if (odpowiedz.statusCode != 200) {
        throw Exception(
          'Nie udało się pobrać prognozy pogody.',
        );
      }

      // Zamieniamy odpowiedź JSON na dane Dart.
      final dane = jsonDecode(
        utf8.decode(odpowiedz.bodyBytes),
      ) as Map<String, dynamic>;

      // Pobieramy dane dzienne.
      final dzienne = dane['daily'] as Map<String, dynamic>;

      final daty = dzienne['time'] as List;
      final temperaturyMin =
          dzienne['temperature_2m_min'] as List;

      final temperaturyMax =
          dzienne['temperature_2m_max'] as List;

      final opady =
          dzienne['precipitation_probability_max'] as List;

      final wiatr =
          dzienne['wind_speed_10m_max'] as List;

      // Lista, w której zapiszemy otrzymane prognozy.
      final List<Pogoda> prognozy = [];

      // Przetwarzamy dane każdego dnia.
      for (int i = 0; i < daty.length; i++) {

        final data = daty[i] as String;

        // Wybieramy tylko dni należące
        // do terminu zaplanowanego wyjazdu.
        if (data.compareTo(poczatek) < 0 ||
            data.compareTo(koniec) > 0) {
          continue;
        }

        // Sprawdzamy, czy API zwróciło komplet danych.
        if (temperaturyMin[i] is! num ||
            temperaturyMax[i] is! num ||
            opady[i] is! num ||
            wiatr[i] is! num) {
          throw const FormatException(
            'Niekompletne dane pogodowe.',
          );
        }

        // Tworzymy obiekt Pogoda.
        final pogoda = Pogoda(
          dzien: DateTime.parse(data),

          temperaturaMin:
              (temperaturyMin[i] as num).toDouble(),

          temperaturaMax:
              (temperaturyMax[i] as num).toDouble(),

          ryzykoOpadow:
              (opady[i] as num).round(),

          wiatrKmH:
              (wiatr[i] as num).toDouble(),
        );

        // Dodajemy dzień do listy.
        prognozy.add(pogoda);
      }

      // Zwracamy gotową prognozę.
      return prognozy;

    } on SocketException {

      // Brak połączenia z internetem.
      throw Exception(
        'Brak połączenia z internetem.',
      );

    } on TimeoutException {

      // Serwer nie odpowiedział w ciągu 10 sekund.
      throw Exception(
        'Przekroczono czas oczekiwania. Spróbuj ponownie.',
      );

    } on http.ClientException {

      // Problem z połączeniem sieciowym.
      throw Exception(
        'Wystąpił problem z połączeniem internetowym.',
      );

    } on FormatException {

      // Serwer zwrócił nieprawidłowe dane.
      throw Exception(
        'Nie udało się odczytać danych pogodowych.',
      );
    }
  }

  // Funkcja pomocnicza formatująca datę.
  String _formatujDate(DateTime data) {

    final rok = data.year;

    final miesiac =
        data.month.toString().padLeft(2, '0');

    final dzien =
        data.day.toString().padLeft(2, '0');

    return '$rok-$miesiac-$dzien';
  }
}