import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../uslugi/stan_wyjazdow.dart';

import '../komponenty/wspolne.dart';
import '../modele/lokalizacja.dart';
import '../modele/pogoda.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';
import '../uslugi/blad_api.dart';
import '../uslugi/usluga_miejscowosci.dart';
import '../uslugi/usluga_pogodowa.dart';

// Każdy wiersz porównania zawiera prognozy na TEN SAM dzień.
class _DzienPorownania {
  final Pogoda start;
  final Pogoda cel;
  const _DzienPorownania(this.start, this.cel);
}

enum _StanPrognozy { oczekiwanie, ladowanie, gotowe, blad }

/// Porównuje prawdziwe prognozy Open-Meteo dla dwóch miejscowości.
/// W tej fazie miejsce startu wybieramy ręcznie; GPS dodamy później.
class PorownaniePogody extends StatefulWidget {
  final Wyjazd wyjazd;
  const PorownaniePogody({super.key, required this.wyjazd});

  @override
  State<PorownaniePogody> createState() => _PorownaniePogodyState();
}

class _PorownaniePogodyState extends State<PorownaniePogody> {
  final _uslugaMiejscowosci = UslugaMiejscowosci();
  final _uslugaPogodowa = UslugaPogodowa();
  final _kontrolerStartu = TextEditingController();

  Lokalizacja? _miejsceStartu;
  List<Lokalizacja> _wyniki = [];
  List<_DzienPorownania> _porownania = [];
  bool _szukanie = false;
  bool _szukano = false;
  String? _bladMiasta;
  String? _bladPrognozy;
  bool _problemSieciowy = false;
  _StanPrognozy _stan = _StanPrognozy.oczekiwanie;
  DateTime? _pobrano;
  bool _zPamieci = false;
  int _numerWyszukiwania = 0;
  @override
  void initState() {
    super.initState();
    _odczytajPrognoze();
  }

  Map<String, dynamic> _pogodaDoMapy(Pogoda p) => {
    'dzien': p.dzien.toIso8601String(),
    'min': p.temperaturaMin,
    'max': p.temperaturaMax,
    'opady': p.ryzykoOpadow,
    'wiatr': p.wiatrKmH,
  };
  Pogoda _pogodaZMapy(dynamic p) => Pogoda(
    dzien: DateTime.parse(p['dzien'] as String),
    temperaturaMin: (p['min'] as num).toDouble(),
    temperaturaMax: (p['max'] as num).toDouble(),
    ryzykoOpadow: p['opady'] as int,
    wiatrKmH: (p['wiatr'] as num).toDouble(),
  );
  Future<void> _odczytajPrognoze() async {
    if (widget.wyjazd.id == null) return;
    try {
      final stan = context.read<StanWyjazdow>();
      final dane = await stan.baza.pobierzPrognoze(widget.wyjazd.id!, stan.uid);
      if (!mounted ||
          dane == null ||
          _numerPobrania != 0 ||
          _numerWyszukiwania != 0) {
        return;
      }
      final miejsce = dane['start'] as Map<String, dynamic>;
      setState(() {
        _miejsceStartu = Lokalizacja(
          nazwa: miejsce['nazwa'] as String,
          szerokosc: (miejsce['szerokosc'] as num).toDouble(),
          dlugosc: (miejsce['dlugosc'] as num).toDouble(),
        );
        _kontrolerStartu.text = _miejsceStartu!.nazwa;
        _porownania = (dane['pary'] as List)
            .map(
              (p) => _DzienPorownania(
                _pogodaZMapy(p['start']),
                _pogodaZMapy(p['cel']),
              ),
            )
            .toList();
        _pobrano = DateTime.parse(dane['pobrano'] as String);
        _zPamieci = true;
        _stan = _StanPrognozy.gotowe;
      });
    } catch (_) {
      /* Brak pamięci podręcznej nie blokuje pobierania. */
    }
  }

  int _numerPobrania = 0;

  @override
  void dispose() {
    _numerWyszukiwania++;
    _numerPobrania++;
    _kontrolerStartu.dispose();
    _uslugaMiejscowosci.zamknij();
    _uslugaPogodowa.zamknij();
    super.dispose();
  }

  void _zmienionoStart(String tekst) {
    _numerWyszukiwania++;
    _numerPobrania++;
    setState(() {
      _miejsceStartu = null;
      _wyniki = [];
      _porownania = [];
      _pobrano = null;
      _zPamieci = false;
      _szukano = false;
      _szukanie = false;
      _bladMiasta = null;
      _bladPrognozy = null;
      _stan = _StanPrognozy.oczekiwanie;
    });
  }

  Future<void> _szukajMiasta() async {
    if (_kontrolerStartu.text.trim().length < 2) {
      setState(() => _bladMiasta = 'Wpisz co najmniej 2 znaki.');
      return;
    }
    final numer = ++_numerWyszukiwania;
    setState(() {
      _szukanie = true;
      _szukano = false;
      _wyniki = [];
      _bladMiasta = null;
    });
    try {
      final znalezione = await _uslugaMiejscowosci.wyszukajMiejscowosci(
        _kontrolerStartu.text,
      );
      if (!mounted || numer != _numerWyszukiwania) return;
      setState(() {
        _wyniki = znalezione;
        _szukano = true;
      });
    } on BladApi catch (blad) {
      if (!mounted || numer != _numerWyszukiwania) return;
      setState(() => _bladMiasta = blad.komunikat);
    } catch (_) {
      if (!mounted || numer != _numerWyszukiwania) return;
      setState(() => _bladMiasta = 'Nieoczekiwany problem z wyszukiwaniem.');
    } finally {
      if (mounted && numer == _numerWyszukiwania) {
        setState(() => _szukanie = false);
      }
    }
  }

  void _wybierzMiasto(Lokalizacja miejsce) {
    setState(() {
      _miejsceStartu = miejsce;
      _kontrolerStartu.text = miejsce.nazwa;
      _wyniki = [];
      _szukano = false;
      _bladMiasta = null;
    });
    FocusScope.of(context).unfocus();
    // Po wybraniu miejsca automatycznie pobieramy prognozę.
    _pobierzPrognozy();
  }

  Future<void> _pobierzPrognozy() async {
    final start = _miejsceStartu;
    final cel = widget.wyjazd.lokalizacjaDocelowa;
    if (start == null || cel == null) return;

    final numer = ++_numerPobrania;
    setState(() {
      _stan = _StanPrognozy.ladowanie;
      _bladPrognozy = null;
      _problemSieciowy = false;
    });

    try {
      final wyniki = await Future.wait([
        _uslugaPogodowa.pobierzPrognoze(
          lokalizacja: start,
          dataPoczatkowa: widget.wyjazd.poczatek,
          dataKoncowa: widget.wyjazd.koniec,
        ),
        _uslugaPogodowa.pobierzPrognoze(
          lokalizacja: cel,
          dataPoczatkowa: widget.wyjazd.poczatek,
          dataKoncowa: widget.wyjazd.koniec,
        ),
      ]);
      if (!mounted || numer != _numerPobrania) return;

      // Porównujemy tylko dni, dla których mamy OBIE prognozy.
      final miejsceDocelowe = <String, Pogoda>{
        for (final dzien in wyniki[1]) _kluczDaty(dzien.dzien): dzien,
      };
      final pary = <_DzienPorownania>[];
      for (final dzien in wyniki[0]) {
        final drugi = miejsceDocelowe[_kluczDaty(dzien.dzien)];
        if (drugi != null) pary.add(_DzienPorownania(dzien, drugi));
      }
      if (widget.wyjazd.id != null) {
        final stan = context.read<StanWyjazdow>();
        try {
          await stan.baza.zapiszPrognoze(widget.wyjazd.id!, stan.uid, {
            'poczatek': widget.wyjazd.poczatek.toIso8601String(),
            'koniec': widget.wyjazd.koniec.toIso8601String(),
            'start': {
              'nazwa': start.nazwa,
              'szerokosc': start.szerokosc,
              'dlugosc': start.dlugosc,
            },
            'pary': [
              for (final p in pary)
                {'start': _pogodaDoMapy(p.start), 'cel': _pogodaDoMapy(p.cel)},
            ],
          });
        } catch (_) {
          /* Dane są nadal dostępne w pamięci. */
        }
      }
      if (!mounted || numer != _numerPobrania) return;
      setState(() {
        _pobrano = DateTime.now();
        _zPamieci = false;
        _porownania = pary;
        _stan = _StanPrognozy.gotowe;
      });
    } on BladApi catch (blad) {
      if (!mounted || numer != _numerPobrania) return;
      setState(() {
        _stan = _pobrano == null ? _StanPrognozy.blad : _StanPrognozy.gotowe;
        _zPamieci = _pobrano != null;
        _bladPrognozy = blad.komunikat;
        _problemSieciowy = blad is BladPolaczenia;
      });
    } catch (_) {
      if (!mounted || numer != _numerPobrania) return;
      setState(() {
        _stan = _pobrano == null ? _StanPrognozy.blad : _StanPrognozy.gotowe;
        _zPamieci = _pobrano != null;
        _bladPrognozy = 'Wystąpił nieoczekiwany błąd pobierania prognozy.';
      });
    }
  }

  String _kluczDaty(DateTime data) =>
      '${data.year}-${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  String _wskazowkaTemperatura() {
    if (_porownania.isEmpty) return '';
    final sumaRoznic = _porownania.fold<double>(
      0,
      (suma, para) =>
          suma + para.cel.temperaturaMax - para.start.temperaturaMax,
    );
    final roznica = sumaRoznic / _porownania.length;
    if (roznica <= -5) {
      return 'W miejscu docelowym maksymalne temperatury będą średnio '
          'o ${roznica.abs().toStringAsFixed(1)}°C niższe. '
          'Zabierz cieplejsze ubrania.';
    }
    if (roznica >= 5) {
      return 'W miejscu docelowym maksymalne temperatury będą średnio '
          'o ${roznica.toStringAsFixed(1)}°C wyższe. '
          'Rozważ lżejsze ubrania.';
    }
    return 'Średnie maksymalne temperatury w obu miejscach są zbliżone.';
  }

  @override
  Widget build(BuildContext context) {
    final wyjazd = widget.wyjazd;
    final poczatekZa = dniDo(wyjazd.poczatek);
    final koniecZa = dniDo(wyjazd.koniec);
    final prognozaNiedostepna = poczatekZa > 15 || koniecZa < 0;
    // Daty kalendarzowe liczymy w UTC, by zmiana czasu zimowy/letni
    // nie skróciła długości podróży o jeden dzień.
    final wszystkieDni =
        DateTime.utc(wyjazd.koniec.year, wyjazd.koniec.month, wyjazd.koniec.day)
            .difference(
              DateTime.utc(
                wyjazd.poczatek.year,
                wyjazd.poczatek.month,
                wyjazd.poczatek.day,
              ),
            )
            .inDays +
        1;
    final tylkoFragment = _porownania.length < wszystkieDni;
    final maxRyzyko = _porownania.fold<int>(
      0,
      (wynik, para) =>
          wynik > para.cel.ryzykoOpadow ? wynik : para.cel.ryzykoOpadow,
    );
    final maxWiatr = _porownania.fold<double>(
      0,
      (wynik, para) => wynik > para.cel.wiatrKmH ? wynik : para.cel.wiatrKmH,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Porównanie pogody')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 35),
        children: [
          const TytulSekcji('Warunki podczas wyjazdu'),
          Text(
            '${formatujDate(wyjazd.poczatek)} – ${formatujDate(wyjazd.koniec)}',
            style: const TextStyle(color: tekstPomocniczy),
          ),
          const SizedBox(height: 15),
          const BialaKarta(
            dziecko: Row(
              children: [
                Icon(Icons.cloud_done_outlined, color: niebieski),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Dane pogodowe pochodzą z Open-Meteo. '
                    'Miejsce startu wybieramy na razie ręcznie (GPS dodamy później).',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (wyjazd.lokalizacjaDocelowa == null) ...[
            const BialaKarta(
              dziecko: Column(
                children: [
                  Icon(Icons.place_outlined, color: niebieski, size: 36),
                  SizedBox(height: 10),
                  Text('Ten wyjazd nie ma zapisanych współrzędnych celu.'),
                  SizedBox(height: 8),
                  Text(
                    'Wróć do szczegółów, wybierz Edytuj i wyszukaj '
                    'miejscowość docelową. To potrzebne do pobrania prognozy.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tekstPomocniczy),
                  ),
                ],
              ),
            ),
          ] else if (prognozaNiedostepna) ...[
            BialaKarta(
              dziecko: Column(
                children: [
                  const Icon(
                    Icons.event_busy_outlined,
                    color: niebieski,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    koniecZa < 0
                        ? 'Wyjazd już się zakończył. Ta funkcja pokazuje tylko prognozy.'
                        : 'Prognoza na ten termin nie jest jeszcze dostępna.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Prognozy obejmują maksymalnie 16 dni, licząc z dzisiejszym. '
                    'Sprawdź bliżej terminu wyjazdu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tekstPomocniczy),
                  ),
                ],
              ),
            ),
          ] else ...[
            const TytulSekcji('Miejsce rozpoczęcia podróży'),
            TextField(
              controller: _kontrolerStartu,
              onChanged: _zmienionoStart,
              onSubmitted: (_) => _szukajMiasta(),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Np. Warszawa',
                labelText: 'Wyszukaj miejsce startu',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.my_location_outlined),
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _szukanie ? null : _szukajMiasta,
                icon: const Icon(Icons.search),
                label: const Text('Szukaj miejscowości'),
              ),
            ),
            if (_szukanie) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 7),
              const Text('Wyszukiwanie miejscowości...'),
            ],
            if (_bladMiasta != null) ...[
              const SizedBox(height: 8),
              Text(
                _bladMiasta!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (_szukano && _wyniki.isEmpty)
              const Text('Nie znaleziono miejscowości. Spróbuj innej nazwy.'),
            if (_wyniki.isNotEmpty) ...[
              const Text('Wybierz miejscowość z listy:'),
              Card(
                child: Column(
                  children: [
                    for (final miejsce in _wyniki)
                      ListTile(
                        title: Text(miejsce.nazwa),
                        leading: const Icon(Icons.place_outlined),
                        onTap: () => _wybierzMiasto(miejsce),
                      ),
                  ],
                ),
              ),
            ],
            if (_miejsceStartu != null) ...[
              const SizedBox(height: 13),
              Text(
                'Start: ${_miejsceStartu!.nazwa}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                'Cel: ${wyjazd.lokalizacjaDocelowa!.nazwa}',
                style: const TextStyle(color: tekstPomocniczy),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _stan == _StanPrognozy.ladowanie
                      ? null
                      : _pobierzPrognozy,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Odśwież prognozę'),
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (_pobrano != null && _stan == _StanPrognozy.gotowe) ...[
              BialaKarta(
                dziecko: Text(
                  'Pobrano: ${formatujDate(_pobrano!)} ${_pobrano!.hour.toString().padLeft(2, '0')}:${_pobrano!.minute.toString().padLeft(2, '0')}. ${_zPamieci ? 'Zapisana prognoza może być nieaktualna.' : ''}',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_stan == _StanPrognozy.ladowanie)
              const BialaKarta(
                dziecko: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Pobieranie prawdziwej prognozy z Open-Meteo...'),
                  ],
                ),
              )
            else if (_stan == _StanPrognozy.blad)
              BialaKarta(
                dziecko: Column(
                  children: [
                    Icon(
                      _problemSieciowy ? Icons.wifi_off : Icons.error_outline,
                      color: niebieski,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _bladPrognozy ?? 'Nie udało się pobrać danych.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _pobierzPrognozy,
                      child: const Text('Spróbuj ponownie'),
                    ),
                  ],
                ),
              )
            else if (_stan == _StanPrognozy.gotowe && _porownania.isEmpty)
              const BialaKarta(
                dziecko: Text(
                  'Brak wspólnych dni prognozy dla obu lokalizacji.',
                ),
              )
            else if (_stan == _StanPrognozy.gotowe) ...[
              if (tylkoFragment) ...[
                const BialaKarta(
                  dziecko: Row(
                    children: [
                      Icon(Icons.info_outline, color: niebieski),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Prognoza obejmuje tylko część wyjazdu. '
                          'Nie przedstawiamy jej jako prognozy na cały pobyt.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
              ],
              TytulSekcji('Prognoza dzień po dniu (${_porownania.length})'),
              for (final para in _porownania)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: BialaKarta(
                    dziecko: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatujDate(para.start.dzien),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _PogodaMiejsca(
                                tytul: 'Miejsce startu',
                                pogoda: para.start,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _PogodaMiejsca(
                                tytul: 'Miejsce docelowe',
                                pogoda: para.cel,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              const TytulSekcji('Wskazówki do pakowania'),
              BialaKarta(
                dziecko: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_wskazowkaTemperatura()),
                    if (maxRyzyko >= 50) ...[
                      const SizedBox(height: 10),
                      Text(
                        'W miejscu docelowym prognozowane jest ryzyko '
                        'opadów do $maxRyzyko%. Rozważ kurtkę przeciwdeszczową.',
                      ),
                    ],
                    if (maxWiatr >= 30) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Maksymalny wiatr może osiągnąć '
                        '${maxWiatr.round()} km/h. Weź pod uwagę wietrzne warunki.',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Źródło: Open-Meteo Forecast API. Prognoza może się zmieniać.',
                style: TextStyle(color: tekstPomocniczy, fontSize: 12),
              ),
            ] else if (_miejsceStartu == null) ...[
              const BialaKarta(
                dziecko: Text(
                  'Wyszukaj i wybierz miejsce startu, '
                  'aby pobrać porównanie pogody.',
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PogodaMiejsca extends StatelessWidget {
  final String tytul;
  final Pogoda pogoda;
  const _PogodaMiejsca({required this.tytul, required this.pogoda});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tytul, style: const TextStyle(color: tekstPomocniczy, fontSize: 12)),
      const SizedBox(height: 7),
      Text(
        '${pogoda.temperaturaMax.round()}°C',
        style: const TextStyle(
          fontSize: 25,
          color: niebieski,
          fontWeight: FontWeight.bold,
        ),
      ),
      Text('Min: ${pogoda.temperaturaMin.round()}°C'),
      Text('Opady: ${pogoda.ryzykoOpadow}%'),
      Text('Wiatr: ${pogoda.wiatrKmH.round()} km/h'),
    ],
  );
}
