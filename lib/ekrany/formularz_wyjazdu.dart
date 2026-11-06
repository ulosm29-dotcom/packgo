import 'package:flutter/material.dart';

import '../komponenty/wspolne.dart';
import '../modele/lokalizacja.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';
import '../uslugi/usluga_miejscowosci.dart';

// EKRAN 2: tworzenie i edytowanie wyjazdu.
// Nazwy miejscowości wyszukujemy przez prawdziwe API Open-Meteo.
class FormularzWyjazdu extends StatefulWidget {
  final Wyjazd? edytowany;
  const FormularzWyjazdu({super.key, this.edytowany});

  @override
  State<FormularzWyjazdu> createState() => _FormularzWyjazduState();
}

class _FormularzWyjazduState extends State<FormularzWyjazdu> {
  final _formularz = GlobalKey<FormState>();
  final _uslugaMiejscowosci = UslugaMiejscowosci();

  late final TextEditingController _nazwa;
  late final TextEditingController _cel;

  DateTimeRange? _termin;
  Lokalizacja? _wybranaLokalizacja;

  List<Lokalizacja> _wyniki = [];
  bool _szukanieTrwa = false;
  bool _wyszukiwano = false;
  String? _bladWyszukiwania;

  // Pomaga ignorować odpowiedzi starych zapytań, gdy tekst się zmieni.
  int _numerZapytania = 0;

  @override
  void initState() {
    super.initState();
    _nazwa = TextEditingController(text: widget.edytowany?.nazwa ?? '');
    _cel = TextEditingController(text: widget.edytowany?.cel ?? '');
    _wybranaLokalizacja = widget.edytowany?.lokalizacjaDocelowa;

    if (widget.edytowany != null) {
      _termin = DateTimeRange(
        start: widget.edytowany!.poczatek,
        end: widget.edytowany!.koniec,
      );
    }
  }

  @override
  void dispose() {
    _numerZapytania++; // Ignorujemy odpowiedzi po zamknięciu ekranu.
    _uslugaMiejscowosci.zamknij();
    _nazwa.dispose();
    _cel.dispose();
    super.dispose();
  }

  Future<void> _wybierzTermin() async {
    final dzis = DateUtils.dateOnly(DateTime.now());
    final zakres = await showDateRangePicker(
      context: context,
      firstDate: widget.edytowany == null ? dzis : DateTime(2020),
      lastDate: dzis.add(const Duration(days: 730)),
      initialDateRange: _termin,
      helpText: 'Wybierz termin wyjazdu',
    );
    if (zakres != null && mounted) setState(() => _termin = zakres);
  }

  // Gdy użytkownik zacznie zmieniać nazwę, poprzedni wybór traci ważność.
  void _zmienionoMiejscowosc(String tekst) {
    _numerZapytania++;
    setState(() {
      _wybranaLokalizacja = null;
      _wyniki = [];
      _wyszukiwano = false;
      _bladWyszukiwania = null;
      _szukanieTrwa = false;
    });
  }

  Future<void> _wyszukajMiejscowosc() async {
    final nazwa = _cel.text.trim();
    if (nazwa.length < 2) {
      setState(() {
        _bladWyszukiwania = 'Wpisz co najmniej 2 znaki.';
        _wyniki = [];
        _wyszukiwano = false;
      });
      return;
    }

    final numer = ++_numerZapytania;
    setState(() {
      _szukanieTrwa = true;
      _bladWyszukiwania = null;
      _wyniki = [];
      _wyszukiwano = false;
    });

    try {
      final wyniki = await _uslugaMiejscowosci.wyszukajMiejscowosci(nazwa);
      if (!mounted || numer != _numerZapytania) return;
      setState(() {
        _wyniki = wyniki;
        _wyszukiwano = true;
      });
    } catch (blad) {
      if (!mounted || numer != _numerZapytania) return;
      setState(() {
        _bladWyszukiwania =
            blad.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted && numer == _numerZapytania) {
        setState(() => _szukanieTrwa = false);
      }
    }
  }

  void _wybierzMiejscowosc(Lokalizacja lokalizacja) {
    setState(() {
      _wybranaLokalizacja = lokalizacja;
      _cel.text = lokalizacja.nazwa;
      _wyniki = [];
      _wyszukiwano = false;
      _bladWyszukiwania = null;
    });
    FocusScope.of(context).unfocus();
  }

  void _zapisz() {
    if (!_formularz.currentState!.validate()) return;
    if (_termin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wybierz termin wyjazdu.')),
      );
      return;
    }

    // Nie zapisujemy samej nazwy bez współrzędnych z API.
    if (_wybranaLokalizacja == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wyszukaj miejscowość i wybierz ją z wyników.'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      Wyjazd(
        nazwa: _nazwa.text.trim(),
        cel: _wybranaLokalizacja!.nazwa,
        lokalizacjaDocelowa: _wybranaLokalizacja,
        poczatek: _termin!.start,
        koniec: _termin!.end,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.edytowany == null ? 'Nowy wyjazd' : 'Edytuj wyjazd'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formularz,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TytulSekcji('Informacje o podróży'),
                const SizedBox(height: 12),
                const Text(
                  'Wyszukaj i wybierz miejscowość docelową. '
                  'PackGo zapisze jej współrzędne potrzebne do prognozy pogody.',
                ),
                const SizedBox(height: 22),
                TextFormField(
                  controller: _nazwa,
                  decoration: const InputDecoration(
                    labelText: 'Nazwa wyjazdu',
                    prefixIcon: Icon(Icons.luggage_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (tekst) => (tekst == null || tekst.trim().isEmpty)
                      ? 'Podaj nazwę wyjazdu'
                      : null,
                ),
                const SizedBox(height: 17),
                TextFormField(
                  controller: _cel,
                  onChanged: _zmienionoMiejscowosc,
                  onFieldSubmitted: (_) => _wyszukajMiejscowosc(),
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    labelText: 'Miejsce docelowe',
                    hintText: 'Np. Zakopane',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (tekst) => (tekst == null || tekst.trim().isEmpty)
                      ? 'Podaj miejscowość'
                      : null,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _szukanieTrwa ? null : _wyszukajMiejscowosc,
                    icon: const Icon(Icons.search),
                    label: const Text('Szukaj miejscowości'),
                  ),
                ),
                if (_szukanieTrwa) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text('Wyszukiwanie miejscowości...'),
                ],
                if (_bladWyszukiwania != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _bladWyszukiwania!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  const Text('Sprawdź połączenie i spróbuj ponownie.'),
                ],
                if (_wyszukiwano && _wyniki.isEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Nie znaleziono miejscowości. Spróbuj innej nazwy.'),
                ],
                if (_wyniki.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Wybierz miejscowość z listy:'),
                  Card(
                    child: Column(
                      children: [
                        for (final lokalizacja in _wyniki)
                          ListTile(
                            leading: const Icon(Icons.place_outlined),
                            title: Text(lokalizacja.nazwa),
                            onTap: () => _wybierzMiejscowosc(lokalizacja),
                          ),
                      ],
                    ),
                  ),
                ],
                if (_wybranaLokalizacja != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wybrano: ${_wybranaLokalizacja!.nazwa}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _wybierzTermin,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(_termin == null
                        ? 'Wybierz termin'
                        : '${formatujDate(_termin!.start)} – ${formatujDate(_termin!.end)}'),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _zapisz,
                    icon: const Icon(Icons.check),
                    label: const Text('Zapisz wyjazd'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
