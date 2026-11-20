import '../modele/wyjazd.dart';
import '../modele/lokalizacja.dart';

bool aktualnaPrognoza(Map<String, dynamic> dane, Wyjazd w) {
  bool zgodne(dynamic zapis, Lokalizacja? miejsce) =>
      zapis is Map &&
      miejsce != null &&
      zapis['szerokosc'] == miejsce.szerokosc &&
      zapis['dlugosc'] == miejsce.dlugosc;
  return zgodne(dane['start'], w.miejsceStartu) &&
      zgodne(dane['cel'], w.lokalizacjaDocelowa) &&
      dane['poczatek'] == w.poczatek.toIso8601String() &&
      dane['koniec'] == w.koniec.toIso8601String();
}
