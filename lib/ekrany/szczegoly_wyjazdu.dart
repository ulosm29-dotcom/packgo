import 'dart:async';

import '../modele/lokalizacja.dart';
import '../uslugi/usluga_gps.dart';
import '../uslugi/usluga_miejscowosci.dart';
import '../uslugi/blad_api.dart';
import 'wybor_startu.dart';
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
  final _miejscowosci = UslugaMiejscowosci();
  bool _gps = false;
  String? _bladLokalizacji;
  Future<bool> _zapiszStart(Lokalizacja miejsce) async {
    final stan = context.read<StanWyjazdow>();
    return stan.zmien(
      widget.wyjazd,
      stan.kopia(widget.wyjazd)..miejsceStartu = miejsce,
    );
  }

  Future<void> _uzupelnijNazweGps(Lokalizacja miejsce) async {
    final nazwane = await _miejscowosci.nazwijGps(miejsce);
    if (!mounted ||
        identical(nazwane, miejsce) ||
        !identical(widget.wyjazd.miejsceStartu, miejsce)) {
      return;
    }
    final stan = context.read<StanWyjazdow>();
    if (!stan.zapis && stan.wyjazdy.contains(widget.wyjazd)) {
      await _zapiszStart(nazwane);
    }
  }

  @override
  void dispose() {
    _miejscowosci.zamknij();
    super.dispose();
  }

  Future<void> _pobierzGps() async {
    setState(() {
      _gps = true;
      _bladLokalizacji = null;
    });
    try {
      final miejsce = await UslugaGps().pobierz();
      if (mounted && await _zapiszStart(miejsce) && mounted) {
        unawaited(_uzupelnijNazweGps(miejsce));
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _bladLokalizacji = e is BladApi
              ? e.komunikat
              : 'Nie udało się pobrać GPS. Wybierz start ręcznie lub spróbuj ponownie.',
        );
      }
    } finally {
      if (mounted) setState(() => _gps = false);
    }
  }

  Future<void> _wybierzStart() async {
    final miejsce = await Navigator.push<Lokalizacja>(
      context,
      MaterialPageRoute(builder: (_) => const WyborStartu()),
    );
    if (mounted && miejsce != null) await _zapiszStart(miejsce);
  }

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
                    color: zielony,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const TytulSekcji('Trasa i lokalizacja'),
          BialaKarta(
            dziecko: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Miejsce startu: ${wyjazd.miejsceStartu?.nazwa ?? 'nie wybrano'}',
                ),
                const SizedBox(height: 14),
                if (wyjazd.miejsceStartu?.nazwa.contains('GPS') ?? false)
                  const Text(
                    'Nazwy miejsc: © OpenStreetMap contributors (ODbL)',
                    style: TextStyle(color: tekstPomocniczy, fontSize: 12),
                  ),
                Text(
                  'Odległość do celu: ${wyjazd.odlegloscKm == null ? '—' : formatujLiczbe(wyjazd.odlegloscKm!)} km (w linii prostej)',
                ),
                if (wyjazd.lokalizacjaDocelowa == null)
                  const Text(
                    'Brak współrzędnych celu. Edytuj wyjazd i wybierz miejscowość.',
                  ),
                if (_bladLokalizacji != null) Text(_bladLokalizacji!),
                if (_gps) const LinearProgressIndicator(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _gps || stan.zapis ? null : _pobierzGps,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Użyj aktualnej lokalizacji (GPS)'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _gps || stan.zapis ? null : _wybierzStart,
                    icon: const Icon(Icons.place_outlined),
                    label: const Text('Wybierz miejsce startu ręcznie'),
                  ),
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
