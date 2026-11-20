import 'package:flutter/material.dart';
import '../modele/lokalizacja.dart';
import '../uslugi/usluga_miejscowosci.dart';
import '../uslugi/blad_api.dart';

class WyborStartu extends StatefulWidget {
  const WyborStartu({super.key});
  @override
  State<WyborStartu> createState() => _WyborStartuState();
}

class _WyborStartuState extends State<WyborStartu> {
  final _tekst = TextEditingController();
  final _api = UslugaMiejscowosci();
  List<Lokalizacja> _wyniki = [];
  bool _ladowanie = false;
  String? _blad;
  Future<void> _szukaj() async {
    setState(() {
      _ladowanie = true;
      _blad = null;
      _wyniki = [];
    });
    try {
      final wyniki = await _api.wyszukajMiejscowosci(_tekst.text);
      if (!mounted) return;
      setState(() {
        _wyniki = wyniki;
        if (wyniki.isEmpty) _blad = 'Nie znaleziono miejscowości.';
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _blad = e is BladApi
              ? e.komunikat
              : 'Nie udało się wyszukać miejscowości.',
        );
      }
    } finally {
      if (mounted) setState(() => _ladowanie = false);
    }
  }

  @override
  void dispose() {
    _tekst.dispose();
    _api.zamknij();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Wybierz miejsce startu')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _tekst,
          enabled: !_ladowanie,
          decoration: const InputDecoration(labelText: 'Miejscowość startowa'),
        ),
        FilledButton(
          onPressed: _ladowanie ? null : _szukaj,
          child: const Text('Szukaj'),
        ),
        if (_ladowanie) const Center(child: CircularProgressIndicator()),
        if (_blad != null) Text(_blad!),
        for (final miejsce in _wyniki)
          ListTile(
            title: Text(miejsce.nazwa),
            onTap: () => Navigator.pop(context, miejsce),
          ),
      ],
    ),
  );
}
