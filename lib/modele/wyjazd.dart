import 'package:geolocator/geolocator.dart';
import 'lokalizacja.dart';
import 'przedmiot_pakowania.dart';

// Dane pojedynczej podróży.
class Wyjazd {
  int? id;
  String? uzytkownikId;
  String nazwa;
  String cel;
  DateTime poczatek;
  DateTime koniec;

  // Współrzędne miejscowości wybranej z Open-Meteo.
  // Pole jest opcjonalne, by stare wyjazdy demonstracyjne nadal działały.
  Lokalizacja? lokalizacjaDocelowa;
  Lokalizacja? miejsceStartu;
  double? get odlegloscKm {
    final s = miejsceStartu, c = lokalizacjaDocelowa;
    if (s == null || c == null) return null;
    return Geolocator.distanceBetween(
          s.szerokosc,
          s.dlugosc,
          c.szerokosc,
          c.dlugosc,
        ) /
        1000;
  }

  final List<PrzedmiotPakowania> przedmioty;

  Wyjazd({
    this.id,
    this.uzytkownikId,
    required this.nazwa,
    required this.cel,
    required this.poczatek,
    required this.koniec,
    this.lokalizacjaDocelowa,
    this.miejsceStartu,
    List<PrzedmiotPakowania>? przedmioty,
  }) : przedmioty = przedmioty ?? [];

  int get liczbaSpakowanych =>
      przedmioty.where((przedmiot) => przedmiot.spakowany).length;

  // 0.0 oznacza 0%, 1.0 oznacza 100%.
  double get postep =>
      przedmioty.isEmpty ? 0.0 : liczbaSpakowanych / przedmioty.length;
}
