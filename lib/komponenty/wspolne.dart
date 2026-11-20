import 'package:flutter/material.dart';
import '../modele/wyjazd.dart';

// Wspólna kolorystyka całej aplikacji.
const zielony = Color(0xFF24483E);
const dodatkowy = Color(0xFFC47B5A);
const tlo = Color(0xFFF3EFE7);
const kafelki = Color(0xFFFFFCF7);
const tekstGlowny = Color(0xFF25332D);
const tekstPomocniczy = Color(0xFF58665E);

ThemeData motywPackGo() {
  final schemat = ColorScheme.fromSeed(
    seedColor: zielony,
    primary: zielony,
    secondary: dodatkowy,
    onSecondary: tekstGlowny,
    surface: kafelki,
    onSurface: tekstGlowny,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: schemat,
    scaffoldBackgroundColor: tlo,
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: tekstGlowny,
      displayColor: tekstGlowny,
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: tlo,
      foregroundColor: tekstGlowny,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kafelki,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: zielony,
      foregroundColor: Colors.white,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: zielony,
      linearTrackColor: Color(0xFFE0D9CC),
    ),
  );
}

/// Jedna grafika dla całej aplikacji, dekodowana w ograniczonym rozmiarze.
class Krajobraz extends StatelessWidget {
  const Krajobraz({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/packgo_krajobraz.png',
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    cacheWidth: 940,
    excludeFromSemantics: true,
  );
}

class BanerPodrozy extends StatelessWidget {
  const BanerPodrozy({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: Stack(
      children: [
        const Positioned.fill(child: Krajobraz()),
        Positioned.fill(
          child: ColoredBox(color: zielony.withValues(alpha: 0.72)),
        ),
        const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PackGo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Zaplanuj. Spakuj. Ruszaj.',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class EkranStartowy extends StatelessWidget {
  const EkranStartowy({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Stack(
      children: [
        Positioned.fill(child: Krajobraz()),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xE6F3EFE7),
                  Color(0x33F3EFE7),
                  Color(0x00F3EFE7),
                ],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment(0, -0.65),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.explore_outlined, size: 56, color: dodatkowy),
                SizedBox(height: 16),
                Text(
                  'PackGo',
                  style: TextStyle(
                    fontSize: 42,
                    color: zielony,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 12),
                Text('Zaplanuj. Spakuj. Ruszaj.'),
                SizedBox(height: 28),
                CircularProgressIndicator(
                  semanticsLabel: 'Uruchamianie aplikacji',
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class BialaKarta extends StatelessWidget {
  final Widget dziecko;
  const BialaKarta({super.key, required this.dziecko});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: kafelki,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: dziecko,
  );
}

class TytulSekcji extends StatelessWidget {
  final String tekst;
  const TytulSekcji(this.tekst, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      tekst,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
    ),
  );
}

class PasekPostepu extends StatelessWidget {
  final Wyjazd wyjazd;
  const PasekPostepu({super.key, required this.wyjazd});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Postęp pakowania'),
          Text(
            '${(wyjazd.postep * 100).round()}%',
            style: const TextStyle(color: zielony, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      const SizedBox(height: 9),
      LinearProgressIndicator(
        value: wyjazd.postep,
        minHeight: 9,
        borderRadius: BorderRadius.circular(10),
        backgroundColor: const Color(0xFFE0D9CC),
        color: zielony,
      ),
      const SizedBox(height: 7),
      Text(
        '${wyjazd.liczbaSpakowanych} z ${wyjazd.przedmioty.length} rzeczy spakowanych',
        style: const TextStyle(color: tekstPomocniczy, fontSize: 12),
      ),
    ],
  );
}
