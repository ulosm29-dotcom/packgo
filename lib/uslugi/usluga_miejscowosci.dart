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
      final odpowiedz = await _klient.get(uri).timeout(
            const Duration(seconds: 10),
          );
      if (odpowiedz.statusCode != 200) {
        throw BladApi('Nie udało się wyszukać miejscowości. '
            'Serwer zwrócił kod ${odpowiedz.statusCode}.');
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
        if (miasto is! String ||
            szerokosc is! num ||
            dlugosc is! num) {
          throw const FormatException('Brakuje współrzędnych miejscowości.');
        }

        final region = wartosc['admin1'];
        final kraj = wartosc['country'];
        final czesci = <String>[
          miasto,
          if (region is String && region.isNotEmpty && region != miasto)
            region,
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