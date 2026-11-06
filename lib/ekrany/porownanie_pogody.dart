import 'package:flutter/material.dart';
import '../komponenty/wspolne.dart';
import '../modele/pogoda.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';

// Stany ekranu – na razie przełączane ręcznie (symulacja API).
enum StanPogody { dane, ladowanie, brakInternetu, blad }

// EKRAN 4: porównanie prognoz dla miejsca startu i celu.
class PorownaniePogody extends StatefulWidget {
  final Wyjazd wyjazd;
  const PorownaniePogody({super.key, required this.wyjazd});

  @override
  State<PorownaniePogody> createState() => _PorownaniePogodyState();
}

class _PorownaniePogodyState extends State<PorownaniePogody> {
  StanPogody _stan = StanPogody.dane;

  @override
  Widget build(BuildContext context) {
    final doStartu = dniDo(widget.wyjazd.poczatek);
    final doKonca = dniDo(widget.wyjazd.koniec);
    // Dane dla demonstracji. Open-Meteo podłączymy w następnym etapie.
    final pogodaStart = Pogoda(
      dzien: widget.wyjazd.poczatek,
      temperaturaMin: 12,
      temperaturaMax: 17,
      ryzykoOpadow: 20,
      wiatrKmH: 12,
    );
    final pogodaCel = Pogoda(
      dzien: widget.wyjazd.poczatek,
      temperaturaMin: 4,
      temperaturaMax: widget.wyjazd.cel.toLowerCase().contains('zakopane') ? 9 : 21,
      ryzykoOpadow: 70,
      wiatrKmH: 22,
    );
    final roznica = pogodaCel.temperaturaMax - pogodaStart.temperaturaMax;

    // 16 dni prognozy obejmuje dzisiaj oraz kolejnych 15 dni.
    final niedostepna = doStartu > 15 || doKonca < 0;
    final czesciowa = doStartu <= 15 && doKonca > 15;

    return Scaffold(
      appBar: AppBar(title: const Text('Porównanie pogody')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const TytulSekcji('Warunki podczas wyjazdu'),
          Text(
            '${formatujDate(widget.wyjazd.poczatek)} – ${formatujDate(widget.wyjazd.koniec)}',
            style: const TextStyle(color: tekstPomocniczy),
          ),
          const SizedBox(height: 14),
          const BialaKarta(
            dziecko: Row(children: [
              Icon(Icons.info_outline, color: niebieski),
              SizedBox(width: 10),
              Expanded(
                child: Text('PROTOTYP UI: wartości pogody są fikcyjne. Prawdziwe dane pobierzemy później z API Open-Meteo.'),
              ),
            ]),
          ),
          const SizedBox(height: 17),
          if (niedostepna)
            BialaKarta(
              dziecko: Column(children: [
                const Icon(Icons.event_busy_outlined,
                    color: niebieski, size: 36),
                const SizedBox(height: 10),
                Text(
                  doKonca < 0
                      ? 'Wyjazd już się zakończył.'
                      : 'Prognoza na ten termin nie jest jeszcze dostępna.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Możesz planować pakowanie i sprawdzić prognozę bliżej terminu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tekstPomocniczy),
                ),
              ]),
            )
          else ...[
            if (czesciowa) ...[
              const BialaKarta(
                dziecko: Text('Prognoza obejmuje tylko część wyjazdu. Pozostałe dni będą oznaczone jako niedostępne.'),
              ),
              const SizedBox(height: 14),
            ],
            if (_stan == StanPogody.ladowanie)
              const BialaKarta(
                dziecko: Column(children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Pobieranie prognozy…'),
                ]),
              )
            else if (_stan == StanPogody.brakInternetu ||
                _stan == StanPogody.blad)
              BialaKarta(
                dziecko: Column(children: [
                  Icon(
                    _stan == StanPogody.brakInternetu
                        ? Icons.wifi_off
                        : Icons.error_outline,
                    color: niebieski,
                    size: 36,
                  ),
                  const SizedBox(height: 12),
                  Text(_stan == StanPogody.brakInternetu
                      ? 'Brak połączenia z internetem'
                      : 'Nie udało się pobrać danych'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _stan = StanPogody.dane),
                    child: const Text('Spróbuj ponownie (demo)'),
                  ),
                ]),
              )
            else ...[
              Row(children: [
                Expanded(
                  child: _KartaPogody(
                    miejsce: 'Miejsce startu (przykład)',
                    pogoda: pogodaStart,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KartaPogody(
                    miejsce: widget.wyjazd.cel,
                    pogoda: pogodaCel,
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              const TytulSekcji('Wskazówki do pakowania'),
              BialaKarta(
                dziecko: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(roznica <= -5
                        ? 'W miejscu docelowym będzie wyraźnie chłodniej (przykład).'
                        : roznica >= 5
                            ? 'W miejscu docelowym będzie wyraźnie cieplej (przykład).'
                            : 'Temperatury są zbliżone (przykład).'),
                    const SizedBox(height: 10),
                    const Text('Przy możliwych opadach rozważ parasol lub kurtkę przeciwdeszczową.'),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
          const TytulSekcji('Symulacja stanów ekranu'),
          const Text(
            'Przyciski służą do testowania UI i nie wykonują zapytań sieciowych.',
            style: TextStyle(color: tekstPomocniczy, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final stan in StanPogody.values)
                ChoiceChip(
                  label: Text(switch (stan) {
                    StanPogody.dane => 'Dane',
                    StanPogody.ladowanie => 'Ładowanie',
                    StanPogody.brakInternetu => 'Bez internetu',
                    StanPogody.blad => 'Błąd',
                  }),
                  selected: _stan == stan,
                  onSelected: (_) => setState(() => _stan = stan),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KartaPogody extends StatelessWidget {
  final String miejsce;
  final Pogoda pogoda;
  const _KartaPogody({required this.miejsce, required this.pogoda});

  @override
  Widget build(BuildContext context) => BialaKarta(
        dziecko: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(miejsce,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 12),
            const Icon(Icons.cloud_outlined, size: 30, color: niebieski),
            Text('${pogoda.temperaturaMax.round()}°C',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 28)),
            const SizedBox(height: 12),
            Text('Opady: ${pogoda.ryzykoOpadow}%',
                style: const TextStyle(fontSize: 12)),
            Text('Wiatr: ${pogoda.wiatrKmH.round()} km/h',
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      );
}