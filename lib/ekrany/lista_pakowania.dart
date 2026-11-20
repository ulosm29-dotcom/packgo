import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../uslugi/stan_wyjazdow.dart';
import '../komponenty/wspolne.dart';
import '../modele/przedmiot_pakowania.dart';
import '../modele/wyjazd.dart';

// EKRAN 5: lista pakowania i gotowe szablony.
class ListaPakowania extends StatefulWidget {
  final Wyjazd wyjazd;

  const ListaPakowania({super.key, required this.wyjazd});

  @override
  State<ListaPakowania> createState() => _ListaPakowaniaState();
}

class _DanePrzedmiotu {
  final String nazwa;
  final String kategoria;
  const _DanePrzedmiotu(this.nazwa, this.kategoria);
}

class _ListaPakowaniaState extends State<ListaPakowania> {
  static const kategorie = [
    'Dokumenty',
    'Ubrania',
    'Higiena',
    'Elektronika',
    'Inne',
  ];

  // Gotowe listy nie wymagają internetu ani żadnego API.
  List<PrzedmiotPakowania> _szablon(String typ) => switch (typ) {
    'Weekend' => [
      PrzedmiotPakowania('Dowód osobisty', 'Dokumenty'),
      PrzedmiotPakowania('Telefon', 'Elektronika'),
      PrzedmiotPakowania('Ładowarka', 'Elektronika'),
      PrzedmiotPakowania('Koszulki', 'Ubrania'),
      PrzedmiotPakowania('Bielizna', 'Ubrania'),
      PrzedmiotPakowania('Skarpetki', 'Ubrania'),
      PrzedmiotPakowania('Szczoteczka', 'Higiena'),
      PrzedmiotPakowania('Pasta do zębów', 'Higiena'),
    ],
    'Wakacje' => [
      PrzedmiotPakowania('Dowód osobisty', 'Dokumenty'),
      PrzedmiotPakowania('Bilety lub rezerwacje', 'Dokumenty'),
      PrzedmiotPakowania('Telefon', 'Elektronika'),
      PrzedmiotPakowania('Ładowarka', 'Elektronika'),
      PrzedmiotPakowania('Koszulki', 'Ubrania'),
      PrzedmiotPakowania('Bielizna', 'Ubrania'),
      PrzedmiotPakowania('Strój kąpielowy', 'Ubrania'),
      PrzedmiotPakowania('Krem z filtrem', 'Higiena'),
    ],
    _ => [
      PrzedmiotPakowania('Dowód osobisty', 'Dokumenty'),
      PrzedmiotPakowania('Dokumenty służbowe', 'Dokumenty'),
      PrzedmiotPakowania('Laptop', 'Elektronika'),
      PrzedmiotPakowania('Ładowarka', 'Elektronika'),
      PrzedmiotPakowania('Koszula', 'Ubrania'),
      PrzedmiotPakowania('Spodnie', 'Ubrania'),
      PrzedmiotPakowania('Szczoteczka', 'Higiena'),
    ],
  };

  Future<void> _zmien(void Function(Wyjazd) operacja) async {
    final stan = context.read<StanWyjazdow>();
    final kopia = stan.kopia(widget.wyjazd);
    operacja(kopia);
    await stan.zmien(widget.wyjazd, kopia);
  }

  Future<void> _wybierzSzablon() async {
    final wybrany = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (okno) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Wybierz szablon pakowania')),
            for (final szablon in ['Weekend', 'Wakacje', 'Służbowy'])
              ListTile(
                leading: const Icon(Icons.playlist_add, color: niebieski),
                title: Text(szablon),
                onTap: () => Navigator.pop(okno, szablon),
              ),
          ],
        ),
      ),
    );
    if (wybrany == null || !mounted) return;
    _zmien((kopia) {
      for (final przedmiot in _szablon(wybrany)) {
        final jest = kopia.przedmioty.any(
          (stary) => stary.nazwa.toLowerCase() == przedmiot.nazwa.toLowerCase(),
        );
        if (!jest) kopia.przedmioty.add(przedmiot);
      }
    });
  }

  Future<void> _formularzPrzedmiotu([PrzedmiotPakowania? edytowany]) async {
    final wynik = await showDialog<_DanePrzedmiotu>(
      context: context,
      builder: (_) => _OknoPrzedmiotu(
        nazwaPoczatkowa: edytowany?.nazwa ?? '',
        kategoriaPoczatkowa: edytowany?.kategoria ?? 'Ubrania',
        kategorie: kategorie,
      ),
    );
    if (!mounted || wynik == null) return;
    final indeks = edytowany == null
        ? -1
        : widget.wyjazd.przedmioty.indexOf(edytowany);
    _zmien((kopia) {
      if (edytowany == null) {
        kopia.przedmioty.add(PrzedmiotPakowania(wynik.nazwa, wynik.kategoria));
      } else {
        kopia.przedmioty[indeks].nazwa = wynik.nazwa;
        kopia.przedmioty[indeks].kategoria = wynik.kategoria;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final wyjazd = widget.wyjazd;
    final stan = context.watch<StanWyjazdow>();
    final uzyte = kategorie
        .where((kat) => wyjazd.przedmioty.any((x) => x.kategoria == kat))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Lista pakowania')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: niebieski,
        foregroundColor: Colors.white,
        onPressed: stan.zapis ? null : () => _formularzPrzedmiotu(),
        icon: const Icon(Icons.add),
        label: const Text('Dodaj rzecz'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 115),
        children: [
          if (stan.blad != null) BialaKarta(dziecko: Text(stan.blad!)),
          Text(
            wyjazd.nazwa,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Cel: ${wyjazd.cel}',
            style: const TextStyle(color: tekstPomocniczy),
          ),
          const SizedBox(height: 20),
          BialaKarta(dziecko: PasekPostepu(wyjazd: wyjazd)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.auto_awesome_outlined),
              onPressed: stan.zapis ? null : _wybierzSzablon,
              label: const Text('Wybierz gotowy szablon'),
            ),
          ),
          const SizedBox(height: 14),
          if (wyjazd.przedmioty.isEmpty)
            const BialaKarta(
              dziecko: Text(
                'Lista jest pusta. Wybierz szablon lub dodaj własne rzeczy.',
              ),
            ),
          for (final kategoria in uzyte) ...[
            const SizedBox(height: 18),
            TytulSekcji(kategoria),
            BialaKarta(
              dziecko: Column(
                children: [
                  for (final przedmiot in wyjazd.przedmioty.where(
                    (p) => p.kategoria == kategoria,
                  ))
                    Row(
                      children: [
                        Checkbox(
                          value: przedmiot.spakowany,
                          onChanged: stan.zapis
                              ? null
                              : (wartosc) => _zmien(
                                  (kopia) =>
                                      kopia
                                              .przedmioty[wyjazd.przedmioty
                                                  .indexOf(przedmiot)]
                                              .spakowany =
                                          wartosc ?? false,
                                ),
                        ),
                        Expanded(
                          child: Text(
                            przedmiot.nazwa,
                            style: TextStyle(
                              decoration: przedmiot.spakowany
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: przedmiot.spakowany
                                  ? tekstPomocniczy
                                  : tekstGlowny,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          enabled: !stan.zapis,
                          tooltip: 'Opcje przedmiotu',
                          onSelected: (akcja) {
                            if (akcja == 'edytuj') {
                              _formularzPrzedmiotu(przedmiot);
                            } else {
                              _zmien(
                                (kopia) => kopia.przedmioty.removeAt(
                                  wyjazd.przedmioty.indexOf(przedmiot),
                                ),
                              );
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edytuj',
                              child: Text('Edytuj'),
                            ),
                            PopupMenuItem(value: 'usun', child: Text('Usuń')),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Osobny widget okna posiada swój kontroler tekstu.
// Kontroler zostanie zwolniony dopiero po zamknięciu okna –
// to bezpieczniejsze niż usuwanie go zaraz po Navigator.pop.
class _OknoPrzedmiotu extends StatefulWidget {
  final String nazwaPoczatkowa;
  final String kategoriaPoczatkowa;
  final List<String> kategorie;
  const _OknoPrzedmiotu({
    required this.nazwaPoczatkowa,
    required this.kategoriaPoczatkowa,
    required this.kategorie,
  });

  @override
  State<_OknoPrzedmiotu> createState() => _OknoPrzedmiotuState();
}

class _OknoPrzedmiotuState extends State<_OknoPrzedmiotu> {
  late final TextEditingController _kontroler;
  late String _kategoria;

  @override
  void initState() {
    super.initState();
    _kontroler = TextEditingController(text: widget.nazwaPoczatkowa);
    _kategoria = widget.kategoriaPoczatkowa;
  }

  @override
  void dispose() {
    _kontroler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.nazwaPoczatkowa.isEmpty ? 'Dodaj przedmiot' : 'Edytuj przedmiot',
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _kontroler,
          decoration: const InputDecoration(labelText: 'Nazwa przedmiotu'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _kategoria,
          decoration: const InputDecoration(labelText: 'Kategoria'),
          items: [
            for (final kategoria in widget.kategorie)
              DropdownMenuItem(value: kategoria, child: Text(kategoria)),
          ],
          onChanged: (wartosc) {
            if (wartosc != null) setState(() => _kategoria = wartosc);
          },
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Anuluj'),
      ),
      FilledButton(
        onPressed: _kontroler.text.trim().isEmpty
            ? null
            : () => Navigator.pop(
                context,
                _DanePrzedmiotu(_kontroler.text.trim(), _kategoria),
              ),
        child: const Text('Zapisz'),
      ),
    ],
  );
}
