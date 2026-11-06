// Model prognozy na jeden dzień. Na razie użyjemy danych przykładowych.
class Pogoda {
  final DateTime dzien;
  final double temperaturaMin;
  final double temperaturaMax;
  final int ryzykoOpadow; // Procenty: 0-100.
  final double wiatrKmH;

  const Pogoda({
    required this.dzien,
    required this.temperaturaMin,
    required this.temperaturaMax,
    required this.ryzykoOpadow,
    required this.wiatrKmH,
  });
}