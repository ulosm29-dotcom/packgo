import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../modele/lokalizacja.dart';
import '../modele/pogoda.dart';
import 'blad_api.dart';

/// Odczytuje *rzeczywistą* prognozę dzienną z Open-Meteo.
/// Open-Meteo zapewnia maksymalnie 16 dni, licząc z dzisiejszym.
class UslugaPogodowa {
  final http.Client _klient;
  UslugaPogodowa({http.Client? klient}) : _klient = klient ?? http.Client();

  /// Zwraca tylko dni pobytu, na które prognoza jest dostępna.
  /// Pusta lista oznacza m.in. wyjazd daleko w przyszłości.
  Future<List<Pogoda>> pobierzPrognoze({
    required Lokalizacja lokalizacja,
    required DateTime dataPoczatkowa,
    required DateTime dataKoncowa,
  }) async {
    final poczatek = _dzien(dataPoczatkowa);
    final koniec = _dzien(dataKoncowa);
    if (poczatek.isAfter(koniec)) {
      throw const BladApi('Data końca wyjazdu jest wcześniejsza od początku.');
    }

    final dzis = _dzien(DateTime.now());
    final koniecPrognozy = dzis.add(const Duration(days: 15));
    if (poczatek.isAfter(koniecPrognozy) || koniec.isBefore(dzis)) {
      return [];
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lokalizacja.szerokosc.toString(),
      'longitude': lokalizacja.dlugosc.toString(),
      'daily':
          'temperature_2m_min,temperature_2m_max,'
          'precipitation_probability_max,wind_speed_10m_max',
      'timezone': 'auto',
      'forecast_days': '16',
    });

    try {
      final odpowiedz = await _klient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (odpowiedz.statusCode != 200) {
        throw BladApi(
          'Nie udało się pobrać prognozy. '
          'Serwer zwrócił kod ${odpowiedz.statusCode}.',
        );
      }
      final dane = jsonDecode(utf8.decode(odpowiedz.bodyBytes));
      if (dane is! Map<String, dynamic>) {
        throw const FormatException('Nieprawidłowa odpowiedź pogodowa.');
      }
      final dzienne = dane['daily'];
      if (dzienne is! Map<String, dynamic>) {
        throw const FormatException('Brak prognozy dziennej.');
      }

      final daty = _lista(dzienne, 'time');
      final min = _lista(dzienne, 'temperature_2m_min');
      final max = _lista(dzienne, 'temperature_2m_max');
      final opady = _lista(dzienne, 'precipitation_probability_max');
      final wiatr = _lista(dzienne, 'wind_speed_10m_max');

      final prognozy = <Pogoda>[];
      for (var i = 0; i < daty.length; i++) {
        final data = DateTime.parse(daty[i] as String);
        if (_dzien(data).isBefore(poczatek) || _dzien(data).isAfter(koniec)) {
          continue;
        }
        if (i >= min.length ||
            i >= max.length ||
            i >= opady.length ||
            i >= wiatr.length ||
            min[i] is! num ||
            max[i] is! num ||
            opady[i] is! num ||
            wiatr[i] is! num) {
          throw const FormatException('Niekompletne dane dzienne.');
        }
        prognozy.add(
          Pogoda(
            dzien: _dzien(data),
            temperaturaMin: (min[i] as num).toDouble(),
            temperaturaMax: (max[i] as num).toDouble(),
            ryzykoOpadow: (opady[i] as num).round(),
            wiatrKmH: (wiatr[i] as num).toDouble(),
          ),
        );
      }
      return prognozy;
    } on BladApi {
      rethrow;
    } on SocketException {
      throw const BladPolaczenia();
    } on http.ClientException {
      throw const BladPolaczenia();
    } on TimeoutException {
      throw const BladApi('Przekroczono czas oczekiwania na prognozę.');
    } on FormatException {
      throw const BladApi('Otrzymano nieprawidłowe dane pogodowe.');
    }
  }

  List<dynamic> _lista(Map<String, dynamic> dane, String klucz) {
    final wynik = dane[klucz];
    if (wynik is! List) throw const FormatException('Brak danych dziennych.');
    return wynik;
  }

  DateTime _dzien(DateTime data) => DateTime(data.year, data.month, data.day);

  void zamknij() => _klient.close();
}
