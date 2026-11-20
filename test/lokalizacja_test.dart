import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/modele/lokalizacja.dart';
import 'package:packgo/modele/wyjazd.dart';
import 'package:packgo/uslugi/baza_danych.dart';
import 'package:packgo/uslugi/stan_wyjazdow.dart';
import 'package:packgo/uslugi/pamiec_prognozy.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const start = Lokalizacja(nazwa: 'Warszawa', szerokosc: 52.23, dlugosc: 21.01);
const cel = Lokalizacja(nazwa: 'Kraków', szerokosc: 50.06, dlugosc: 19.94);
Wyjazd wyjazd() => Wyjazd(
  nazwa: 'Test',
  cel: cel.nazwa,
  poczatek: DateTime(2027),
  koniec: DateTime(2027),
  miejsceStartu: start,
  lokalizacjaDocelowa: cel,
);
Map<String, dynamic> prognoza(Wyjazd w) => {
  'start': {'szerokosc': start.szerokosc, 'dlugosc': start.dlugosc},
  'cel': {'szerokosc': cel.szerokosc, 'dlugosc': cel.dlugosc},
  'poczatek': w.poczatek.toIso8601String(),
  'koniec': w.koniec.toIso8601String(),
  'pary': [],
};
void main() {
  sqfliteFfiInit();
  test('Migracja v2 zachowuje wyjazd, przedmioty i zapisaną prognozę', () async {
    final factory = databaseFactoryFfi;
    final path =
        '${await factory.getDatabasesPath()}/gps_migracja_${DateTime.now().microsecondsSinceEpoch}.db';
    final stara = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE wyjazdy (id INTEGER PRIMARY KEY, uzytkownik_id TEXT, nazwa TEXT, cel TEXT, poczatek TEXT, koniec TEXT)',
          );
          await db.execute(
            'CREATE TABLE lokalizacje (wyjazd_id INTEGER PRIMARY KEY, nazwa TEXT, szerokosc REAL, dlugosc REAL)',
          );
          await db.execute(
            'CREATE TABLE przedmioty (id INTEGER PRIMARY KEY, wyjazd_id INTEGER, nazwa TEXT, kategoria TEXT, spakowany INTEGER)',
          );
          await db.execute(
            'CREATE TABLE prognozy (wyjazd_id INTEGER PRIMARY KEY, dane TEXT, pobrano TEXT)',
          );
          await db.insert('wyjazdy', {
            'id': 1,
            'uzytkownik_id': 'a',
            'nazwa': 'Stary',
            'cel': 'Cel',
            'poczatek': '2027-01-01',
            'koniec': '2027-01-01',
          });
          await db.insert('przedmioty', {
            'wyjazd_id': 1,
            'nazwa': 'Telefon',
            'kategoria': 'Inne',
            'spakowany': 1,
          });
          await db.insert('prognozy', {
            'wyjazd_id': 1,
            'dane': '{"pary":[]}',
            'pobrano': '2027-01-01',
          });
        },
      ),
    );
    await stara.close();
    final baza = BazaDanych(factory: factory, sciezka: path);
    try {
      final w = (await baza.pobierz('a')).single;
      expect(w.nazwa, 'Stary');
      expect(w.przedmioty.single.spakowany, isTrue);
      expect(w.miejsceStartu, isNull);
      expect(await baza.pobierzPrognoze(1, 'a'), isNotNull);
      w.miejsceStartu = start;
      await baza.zapisz(w, 'a');
      expect(
        (await baza.pobierz('a')).single.miejsceStartu!.nazwa,
        start.nazwa,
      );
    } finally {
      await baza.zamknij();
      await factory.deleteDatabase(path);
    }
  });
  test('Odległość offline reaguje na zmianę startu i brak celu', () {
    final w = wyjazd();
    expect(w.odlegloscKm, closeTo(252, 3));
    w.miejsceStartu = cel;
    expect(w.odlegloscKm, 0);
    w.lokalizacjaDocelowa = null;
    expect(w.odlegloscKm, isNull);
  });
  test('Prognoza pasuje tylko do zapisanych współrzędnych i dat', () {
    final w = wyjazd();
    final dane = prognoza(w);
    expect(aktualnaPrognoza(dane, w), isTrue);
    w.miejsceStartu = cel;
    expect(aktualnaPrognoza(dane, w), isFalse);
    w.miejsceStartu = start;
    w.lokalizacjaDocelowa = start;
    expect(aktualnaPrognoza(dane, w), isFalse);
    w.lokalizacjaDocelowa = cel;
    w.koniec = DateTime(2028);
    expect(aktualnaPrognoza(dane, w), isFalse);
    expect(aktualnaPrognoza({}, wyjazd()), isFalse);
  });
  test(
    'Start osobny dla wyjazdu, izolacja UID i unieważnianie cache',
    () async {
      final baza = BazaDanych(
        factory: databaseFactoryFfi,
        sciezka: inMemoryDatabasePath,
      );
      addTearDown(baza.zamknij);
      final stan = StanWyjazdow(baza, 'a');
      addTearDown(stan.dispose);
      final w = wyjazd();
      final drugi = wyjazd()..miejsceStartu = cel;
      await stan.dodaj(w);
      await stan.dodaj(drugi);
      await baza.zapiszPrognoze(w.id!, 'a', prognoza(w));
      await stan.wczytaj();
      expect(stan.wyjazdy.first.miejsceStartu!.nazwa, start.nazwa);
      expect(stan.wyjazdy.last.miejsceStartu!.nazwa, cel.nazwa);
      expect(await baza.pobierz('b'), isEmpty);
      await expectLater(baza.zapisz(w, 'b'), throwsStateError);
      expect(await baza.pobierzPrognoze(w.id!, 'a'), isNotNull);
      expect(await stan.zmien(w, stan.kopia(w)..miejsceStartu = cel), isTrue);
      expect(w.odlegloscKm, 0);
      expect(await baza.pobierzPrognoze(w.id!, 'a'), isNull);
      await baza.usun(w.id!, 'a');
      expect(await (await baza.baza).query('starty'), hasLength(1));
    },
  );
}
