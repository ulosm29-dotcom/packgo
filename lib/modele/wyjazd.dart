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

  final List<PrzedmiotPakowania> przedmioty;

  Wyjazd({
    this.id,
    this.uzytkownikId,
    required this.nazwa,
    required this.cel,
    required this.poczatek,
    required this.koniec,
    this.lokalizacjaDocelowa,
    List<PrzedmiotPakowania>? przedmioty,
  }) : przedmioty = przedmioty ?? [];

  int get liczbaSpakowanych =>
      przedmioty.where((przedmiot) => przedmiot.spakowany).length;

  // 0.0 oznacza 0%, 1.0 oznacza 100%.
  double get postep =>
      przedmioty.isEmpty ? 0.0 : liczbaSpakowanych / przedmioty.length;
}
