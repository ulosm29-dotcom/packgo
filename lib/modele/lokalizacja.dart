// Miejscowość wybrana w wyszukiwarce API (oraz przyszły wynik GPS).
class Lokalizacja {
  final String nazwa;
  final double szerokosc;
  final double dlugosc;

  const Lokalizacja({
    required this.nazwa,
    required this.szerokosc,
    required this.dlugosc,
  });
}
