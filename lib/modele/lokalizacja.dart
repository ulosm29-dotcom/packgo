// Model przygotowany do przyszłej integracji GPS i wyszukiwarki miast.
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