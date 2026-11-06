import 'przedmiot_pakowania.dart';

// Dane pojedynczej podróży.
class Wyjazd {
  String nazwa;
  String cel;
  DateTime poczatek;
  DateTime koniec;
  final List<PrzedmiotPakowania> przedmioty;

  Wyjazd({
    required this.nazwa,
    required this.cel,
    required this.poczatek,
    required this.koniec,
    List<PrzedmiotPakowania>? przedmioty,
  }) : przedmioty = przedmioty ?? [];

  int get liczbaSpakowanych =>
      przedmioty.where((przedmiot) => przedmiot.spakowany).length;

  // 0.0 oznacza 0%, 1.0 oznacza 100%.
  double get postep =>
      przedmioty.isEmpty ? 0.0 : liczbaSpakowanych / przedmioty.length;
}