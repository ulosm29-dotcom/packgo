import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../uslugi/stan_wyjazdow.dart';
import '../uslugi/stan_uwierzytelnienia.dart';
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
  Future<void> _dodajWyjazd() async {
    final nowy = await Navigator.push<Wyjazd>(
      context,
      MaterialPageRoute(builder: (_) => const FormularzWyjazdu()),
    );
    if (!mounted || nowy == null) return;
    await context.read<StanWyjazdow>().dodaj(nowy);
  }

  Future<void> _otworzWyjazd(Wyjazd wyjazd) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SzczegolyWyjazdu(wyjazd: wyjazd)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stan = context.watch<StanWyjazdow>();
    final wyjazdy = stan.wyjazdy;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Wyloguj się',
            onPressed: () async {
              try {
                await context.read<StanUwierzytelnienia>().wyloguj();
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nie udało się wylogować.')),
                  );
                }
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
        title: Row(
          children: [
            Image.asset(
              'assets/packgo_ikona.png',
              width: 32,
              height: 32,
              cacheWidth: 96,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 10),
            const Text('PackGo', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: stan.zapis || stan.ladowanie ? null : _dodajWyjazd,
        backgroundColor: zielony,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Dodaj wyjazd'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 115),
        children: [
          const Text(
            'Moje wyjazdy',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Zaplanuj podróż i przygotuj swój bagaż.',
            style: TextStyle(color: tekstPomocniczy),
          ),
          const SizedBox(height: 24),
          if (stan.ladowanie) const Center(child: CircularProgressIndicator()),
          if (stan.blad != null)
            BialaKarta(
              dziecko: Column(
                children: [
                  Text(stan.blad!),
                  if (stan.ladowanie == false && wyjazdy.isEmpty)
                    TextButton(
                      onPressed: stan.wczytaj,
                      child: const Text('Spróbuj ponownie'),
                    ),
                ],
              ),
            ),
          const BanerPodrozy(),
          const SizedBox(height: 28),
          TytulSekcji('Zaplanowane wyjazdy (${wyjazdy.length})'),
          if (wyjazdy.isEmpty && !stan.ladowanie && stan.blad == null)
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
                      Row(
                        children: [
                          const Icon(
                            Icons.travel_explore,
                            color: zielony,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  wyjazd.nazwa,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  wyjazd.cel,
                                  style: const TextStyle(
                                    color: tekstPomocniczy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: tekstPomocniczy,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${formatujDate(wyjazd.poczatek)} – ${formatujDate(wyjazd.koniec)}',
                        style: const TextStyle(color: tekstPomocniczy),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        opisTerminu(wyjazd),
                        style: const TextStyle(
                          color: zielony,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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
}
