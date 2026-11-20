import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../uslugi/stan_wyjazdow.dart';
import '../komponenty/wspolne.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';
import 'formularz_wyjazdu.dart';
import 'porownanie_pogody.dart';
import 'lista_pakowania.dart';

// EKRAN 3: szczegóły wyjazdu i przejście do kolejnych ekranów.
class SzczegolyWyjazdu extends StatefulWidget {
  final Wyjazd wyjazd;

  const SzczegolyWyjazdu({super.key, required this.wyjazd});

  @override
  State<SzczegolyWyjazdu> createState() => _SzczegolyWyjazduState();
}

class _SzczegolyWyjazduState extends State<SzczegolyWyjazdu> {
  Future<void> _edytuj() async {
    final wynik = await Navigator.push<Wyjazd>(
      context,
      MaterialPageRoute(
        builder: (_) => FormularzWyjazdu(edytowany: widget.wyjazd),
      ),
    );
    if (!mounted || wynik == null) return;
    wynik.przedmioty.addAll(widget.wyjazd.przedmioty);
    await context.read<StanWyjazdow>().zmien(widget.wyjazd, wynik);
  }

  Future<void> _usun() async {
    final potwierdzono = await showDialog<bool>(
      context: context,
      builder: (okno) => AlertDialog(
        title: const Text('Usunąć wyjazd?'),
        content: const Text('Wyjazd i jego lista pakowania znikną z listy.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(okno, false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(okno, true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (potwierdzono == true && mounted) {
      final sukces = await context.read<StanWyjazdow>().usun(widget.wyjazd);
      if (sukces && mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wyjazd = widget.wyjazd;
    final stan = context.watch<StanWyjazdow>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Szczegóły wyjazdu'),
        actions: [
          IconButton(
            tooltip: 'Edytuj wyjazd',
            onPressed: stan.zapis ? null : _edytuj,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Usuń wyjazd',
            onPressed: stan.zapis ? null : _usun,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (stan.blad != null) BialaKarta(dziecko: Text(stan.blad!)),
          BialaKarta(
            dziecko: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wyjazd.nazwa,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Cel: ${wyjazd.cel}',
                  style: const TextStyle(color: tekstPomocniczy),
                ),
                const SizedBox(height: 12),
                Text(
                  '${formatujDate(wyjazd.poczatek)} – ${formatujDate(wyjazd.koniec)}',
                ),
                const SizedBox(height: 8),
                Text(
                  '${opisTerminu(wyjazd)} • ${wyjazd.koniec.difference(wyjazd.poczatek).inDays + 1} dni pobytu',
                  style: const TextStyle(
                    color: niebieski,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const TytulSekcji('Trasa i lokalizacja'),
          const BialaKarta(
            dziecko: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.my_location, color: niebieski),
                    SizedBox(width: 9),
                    Expanded(child: Text('Miejsce startu: nie pobrano GPS')),
                  ],
                ),
                SizedBox(height: 14),
                Text(
                  'Odległość do celu: — km (w linii prostej)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 8),
                Text(
                  'GPS i obliczanie odległości podłączymy w kolejnym etapie.',
                  style: TextStyle(color: tekstPomocniczy, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const TytulSekcji('Pogoda podczas podróży'),
          BialaKarta(
            dziecko: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Porównaj pogodę w miejscu startu i w miejscu docelowym.',
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PorownaniePogody(wyjazd: wyjazd),
                      ),
                    ),
                    icon: const Icon(Icons.cloud_outlined),
                    label: const Text('Porównanie pogody'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const TytulSekcji('Moja walizka'),
          BialaKarta(
            dziecko: Column(
              children: [
                PasekPostepu(wyjazd: wyjazd),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ListaPakowania(wyjazd: wyjazd),
                      ),
                    ),
                    icon: const Icon(Icons.checklist),
                    label: const Text('Otwórz listę pakowania'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
