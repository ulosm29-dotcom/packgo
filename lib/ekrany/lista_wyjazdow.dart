import 'package:flutter/material.dart';
import '../komponenty/wspolne.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';
import 'formularz_wyjazdu.dart';
import 'szczegoly_wyjazdu.dart';

// EKRAN 1: strona główna i lista wyjazdów.
class EkranWyjazdow extends StatefulWidget {
  const EkranWyjazdow({super.key});

  @override
  State<EkranWyjazdow> createState() => _EkranWyjazdowState();
}

class _EkranWyjazdowState extends State<EkranWyjazdow> {
  // Dane demonstracyjne – później zastąpimy je bazą SQLite.
  final List<Wyjazd> wyjazdy = [
    Wyjazd(
      nazwa: 'Weekend w górach',
      cel: 'Zakopane',
      poczatek: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 8)),
      koniec: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 11)),
      przedmioty: przykladowePrzedmioty(20, 12),
    ),
    Wyjazd(
      nazwa: 'Wyjazd nad morze',
      cel: 'Gdańsk',
      poczatek: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 30)),
      koniec: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 35)),
      przedmioty: przykladowePrzedmioty(16, 4),
    ),
  ];

  Future<void> _dodajWyjazd() async {
    final nowy = await Navigator.push<Wyjazd>(
      context,
      MaterialPageRoute(builder: (_) => const FormularzWyjazdu()),
    );
    if (!mounted || nowy == null) return;
    setState(() => wyjazdy.add(nowy));
  }

  Future<void> _otworzWyjazd(Wyjazd wyjazd) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SzczegolyWyjazdu(
          wyjazd: wyjazd,
          poZmianie: () {
            if (mounted) setState(() {});
          },
          poUsunieciu: () {
            if (mounted) setState(() => wyjazdy.remove(wyjazd));
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Row(children: [
            Icon(Icons.luggage, color: niebieski),
            SizedBox(width: 10),
            Text('PackGo', style: TextStyle(fontWeight: FontWeight.bold)),
          ]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _dodajWyjazd,
          backgroundColor: niebieski,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Dodaj wyjazd'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 115),
          children: [
            const Text('Moje wyjazdy',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Zaplanuj podróż i przygotuj swój bagaż.',
                style: TextStyle(color: tekstPomocniczy)),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF4F46E5)],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gotowa na podróż?',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Z PackGo niczego nie zapomnisz!',
                          style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                Icon(Icons.flight_takeoff, color: Colors.white, size: 38),
              ]),
            ),
            const SizedBox(height: 28),
            TytulSekcji('Zaplanowane wyjazdy (${wyjazdy.length})'),
            if (wyjazdy.isEmpty)
              const BialaKarta(
                dziecko: Text('Nie masz jeszcze wyjazdów. Dodaj pierwszy!'),
              ),
            for (final wyjazd in wyjazdy)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _otworzWyjazd(wyjazd),
                  child: BialaKarta(
                    dziecko: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.travel_explore,
                              color: niebieski, size: 30),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(wyjazd.nazwa,
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold)),
                                Text(wyjazd.cel,
                                    style: const TextStyle(
                                        color: tekstPomocniczy)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right,
                              color: tekstPomocniczy),
                        ]),
                        const SizedBox(height: 16),
                        Text(
                          '${formatujDate(wyjazd.poczatek)} – ${formatujDate(wyjazd.koniec)}',
                          style: const TextStyle(color: tekstPomocniczy),
                        ),
                        const SizedBox(height: 8),
                        Text(opisTerminu(wyjazd),
                            style: const TextStyle(
                                color: niebieski, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 17),
                        PasekPostepu(wyjazd: wyjazd),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
