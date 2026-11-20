import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../modele/lokalizacja.dart';
import 'blad_api.dart';

/// Wyszukiwanie miejscowości za pomocą Open-Meteo Geocoding API.
/// Klient HTTP można przekazać z testu, bez prawdziwego internetu.
class UslugaMiejscowosci {
  final http.Client _klient;

  UslugaMiejscowosci({http.Client? klient}) : _klient = klient ?? http.Client();

  DateTime? _ostatniaProbaGps;

  /// Nazwa jest dodatkiem: błąd sieci pozostawia oryginalne współrzędne GPS.
  Future<Lokalizacja> nazwijGps(Lokalizacja miejsce) async {
    final teraz = DateTime.now();
    if (_ostatniaProbaGps != null &&
        teraz.difference(_ostatniaProbaGps!) < const Duration(seconds: 1)) {
      return miejsce;
    }
    _ostatniaProbaGps = teraz;
    try {
      final odpowiedz = await _klient
          .get(
            Uri.https('nominatim.openstreetmap.org', '/reverse', {
              'format': 'jsonv2',
              'lat': miejsce.szerokosc.toString(),
              'lon': miejsce.dlugosc.toString(),
              'zoom': '10',
              'accept-language': 'pl',
            }),
            headers: {'User-Agent': 'PackGo/1.0 (student travel planner)'},
          )
          .timeout(const Duration(seconds: 5));
      if (odpowiedz.statusCode != 200) return miejsce;
      final dane = jsonDecode(utf8.decode(odpowiedz.bodyBytes));
      if (dane is! Map<String, dynamic>) return miejsce;
      final adres = dane['address'];
      if (adres is! Map<String, dynamic>) return miejsce;
      for (final klucz in ['city', 'town', 'village', 'municipality']) {
        final nazwa = adres[klucz];
        if (nazwa is String && nazwa.trim().isNotEmpty) {
          return Lokalizacja(
            nazwa: '${nazwa.trim()} (GPS)',
            szerokosc: miejsce.szerokosc,
            dlugosc: miejsce.dlugosc,
          );
        }
      }
    } catch (_) {
      // Nazwa miejscowości nie jest potrzebna do obliczeń ani prognozy.
    }
    return miejsce;
  }

  Future<List<Lokalizacja>> wyszukajMiejscowosci(String tekst) async {
    final nazwa = tekst.trim();
    if (nazwa.length < 2) return [];

    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': nazwa,
      'count': '8',
      'language': 'pl',
      'format': 'json',
    });

    try {
      final odpowiedz = await _klient
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (odpowiedz.statusCode != 200) {
        throw BladApi(
          'Nie udało się wyszukać miejscowości. '
          'Serwer zwrócił kod ${odpowiedz.statusCode}.',
        );
      }

      final dane = jsonDecode(utf8.decode(odpowiedz.bodyBytes));
      if (dane is! Map<String, dynamic>) {
        throw const FormatException('Nieprawidłowy format wyników.');
      }

      final wyniki = dane['results'];
      if (wyniki == null) return []; // Brak wyników to nie błąd internetu.
      if (wyniki is! List) {
        throw const FormatException('Nieprawidłowa lista miejscowości.');
      }

      return wyniki.map((wartosc) {
        if (wartosc is! Map<String, dynamic>) {
          throw const FormatException('Nieprawidłowe dane miejscowości.');
        }
        final miasto = wartosc['name'];
        final szerokosc = wartosc['latitude'];
        final dlugosc = wartosc['longitude'];
        if (miasto is! String || szerokosc is! num || dlugosc is! num) {
          throw const FormatException('Brakuje współrzędnych miejscowości.');
        }

        final region = wartosc['admin1'];
        final kraj = wartosc['country'];
        final czesci = <String>[
          miasto,
          if (region is String && region.isNotEmpty && region != miasto) region,
          if (kraj is String && kraj.isNotEmpty) kraj,
        ];
        return Lokalizacja(
          nazwa: czesci.join(', '),
          szerokosc: szerokosc.toDouble(),
          dlugosc: dlugosc.toDouble(),
        );
      }).toList();
    } on BladApi {
      rethrow;
    } on SocketException {
      throw const BladPolaczenia();
    } on http.ClientException {
      throw const BladPolaczenia();
    } on TimeoutException {
      throw const BladApi('Przekroczono czas oczekiwania. Spróbuj ponownie.');
    } on FormatException {
      throw const BladApi('Nie udało się odczytać wyników wyszukiwania.');
    }
  }

  // Zwalniamy połączenia HTTP, kiedy ekran jest zamykany.
  void zamknij() => _klient.close();
}
