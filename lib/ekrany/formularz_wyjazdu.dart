import 'package:flutter/material.dart';
import '../komponenty/wspolne.dart';
import '../modele/wyjazd.dart';
import '../pomocnicze.dart';

// EKRAN 2: tworzenie i edytowanie wyjazdu.
class FormularzWyjazdu extends StatefulWidget {
  final Wyjazd? edytowany;
  const FormularzWyjazdu({super.key, this.edytowany});

  @override
  State<FormularzWyjazdu> createState() => _FormularzWyjazduState();
}

class _FormularzWyjazduState extends State<FormularzWyjazdu> {
  final _formularz = GlobalKey<FormState>();
  late final TextEditingController _nazwa;
  late final TextEditingController _cel;
  DateTimeRange? _termin;

  @override
  void initState() {
    super.initState();
    _nazwa = TextEditingController(text: widget.edytowany?.nazwa ?? '');
    _cel = TextEditingController(text: widget.edytowany?.cel ?? '');
    if (widget.edytowany != null) {
      _termin = DateTimeRange(
        start: widget.edytowany!.poczatek,
        end: widget.edytowany!.koniec,
      );
    }
  }

  @override
  void dispose() {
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

  void _zapisz() {
    if (!_formularz.currentState!.validate()) return;
    if (_termin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wybierz termin wyjazdu.')),
      );
      return;
    }
    Navigator.pop(
      context,
      Wyjazd(
        nazwa: _nazwa.text.trim(),
        cel: _cel.text.trim(),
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
                const Text(
                  'Na razie wpisujemy miejscowość ręcznie. '
                  'Później dodamy wyszukiwarkę miast z API.',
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
                  decoration: const InputDecoration(
                    labelText: 'Miejsce docelowe',
                    prefixIcon: Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (tekst) => (tekst == null || tekst.trim().isEmpty)
                      ? 'Podaj miejscowość'
                      : null,
                ),
                const SizedBox(height: 17),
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