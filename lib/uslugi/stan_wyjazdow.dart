import 'package:flutter/foundation.dart';
import '../modele/przedmiot_pakowania.dart';
import '../modele/wyjazd.dart';
import 'baza_danych.dart';

class StanWyjazdow extends ChangeNotifier {
  StanWyjazdow(this.baza, this.uid);
  final String uid;
  final BazaDanych baza;
  List<Wyjazd> wyjazdy = [];
  bool ladowanie = true;
  bool zapis = false;
  String? blad;
  bool _zamkniety = false;

  @override
  void dispose() {
    _zamkniety = true;
    super.dispose();
  }

  Future<void> wczytaj() async {
    ladowanie = true;
    blad = null;
    if (!_zamkniety) notifyListeners();
    try {
      wyjazdy = await baza.pobierz(uid);
    } catch (_) {
      blad = 'Nie udało się wczytać danych. Spróbuj ponownie.';
    }
    ladowanie = false;
    if (!_zamkniety) notifyListeners();
  }

  Future<bool> dodaj(Wyjazd w) => _wykonaj(() async {
    w.id = await baza.zapisz(w, uid);
    wyjazdy.add(w);
  });
  Future<bool> zmien(Wyjazd oryginal, Wyjazd dane) => _wykonaj(() async {
    dane.id = oryginal.id;
    dane.uzytkownikId = oryginal.uzytkownikId;
    await baza.zapisz(dane, uid);
    oryginal.nazwa = dane.nazwa;
    oryginal.cel = dane.cel;
    oryginal.poczatek = dane.poczatek;
    oryginal.koniec = dane.koniec;
    oryginal.lokalizacjaDocelowa = dane.lokalizacjaDocelowa;
    oryginal.miejsceStartu = dane.miejsceStartu;
    oryginal.przedmioty
      ..clear()
      ..addAll(dane.przedmioty);
  });
  Future<bool> usun(Wyjazd w) => _wykonaj(() async {
    await baza.usun(w.id!, uid);
    wyjazdy.remove(w);
  });
  Wyjazd kopia(Wyjazd w) => Wyjazd(
    id: w.id,
    uzytkownikId: w.uzytkownikId,
    nazwa: w.nazwa,
    cel: w.cel,
    poczatek: w.poczatek,
    koniec: w.koniec,
    lokalizacjaDocelowa: w.lokalizacjaDocelowa,
    miejsceStartu: w.miejsceStartu,
    przedmioty: w.przedmioty
        .map(
          (p) =>
              PrzedmiotPakowania(p.nazwa, p.kategoria, spakowany: p.spakowany),
        )
        .toList(),
  );
  Future<bool> _wykonaj(Future<void> Function() operacja) async {
    if (zapis) return false;
    zapis = true;
    blad = null;
    if (!_zamkniety) notifyListeners();
    var sukces = false;
    try {
      await operacja();
      sukces = true;
    } catch (_) {
      blad = 'Nie udało się zapisać zmian. Spróbuj ponownie.';
    }
    zapis = false;
    if (!_zamkniety) notifyListeners();
    return sukces;
  }
}
