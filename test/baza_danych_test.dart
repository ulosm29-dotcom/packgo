import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/modele/lokalizacja.dart';
import 'package:packgo/modele/przedmiot_pakowania.dart';
import 'package:packgo/modele/wyjazd.dart';
import 'package:packgo/uslugi/baza_danych.dart';
import 'package:packgo/uslugi/stan_wyjazdow.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  test('CRUD, trwałość i kaskadowe usuwanie', () async {
    final factory = databaseFactoryFfi;
    final path =
        '${await factory.getDatabasesPath()}/packgo_test_${DateTime.now().microsecondsSinceEpoch}.db';
    var baza = BazaDanych(factory: factory, sciezka: path);
    final w = Wyjazd(
      nazwa: 'Wyjazd',
      cel: 'Kraków',
      poczatek: DateTime(2027, 1, 1),
      koniec: DateTime(2027, 1, 4),
      lokalizacjaDocelowa: const Lokalizacja(
        nazwa: 'Kraków',
        szerokosc: 50,
        dlugosc: 19,
      ),
      przedmioty: [PrzedmiotPakowania('Telefon', 'Elektronika')],
    );
    w.id = await baza.zapisz(w, 'uid');
    await baza.zamknij();
    baza = BazaDanych(factory: factory, sciezka: path);
    var zapisany = (await baza.pobierz('uid')).single;
    expect(zapisany.lokalizacjaDocelowa?.szerokosc, 50);
    zapisany.nazwa = 'Nowa nazwa';
    zapisany.przedmioty.single.spakowany = true;
    zapisany.przedmioty.add(PrzedmiotPakowania('Paszport', 'Dokumenty'));
    await baza.zapisz(zapisany, 'uid');
    zapisany = (await baza.pobierz('uid')).single;
    expect(zapisany.nazwa, 'Nowa nazwa');
    expect(zapisany.przedmioty.first.spakowany, isTrue);
    zapisany.przedmioty.removeAt(0);
    zapisany.lokalizacjaDocelowa = null;
    await baza.zapisz(zapisany, 'uid');
    expect(
      (await baza.pobierz('uid')).single.przedmioty.single.nazwa,
      'Paszport',
    );
    expect((await baza.pobierz('uid')).single.lokalizacjaDocelowa, isNull);
    zapisany.lokalizacjaDocelowa = const Lokalizacja(
      nazwa: 'Kraków',
      szerokosc: 50,
      dlugosc: 19,
    );
    await baza.zapisz(zapisany, 'uid');
    await baza.usun(zapisany.id!, 'uid');
    final db = await baza.baza;
    expect(await db.query('przedmioty'), isEmpty);
    expect(await db.query('lokalizacje'), isEmpty);
    await baza.zamknij();
    await factory.deleteDatabase(path);
  });

  test('Provider nie zmienia danych w pamięci po błędzie zapisu', () async {
    final baza = BazaDanych(
      factory: databaseFactoryFfi,
      sciezka: inMemoryDatabasePath,
    );
    final stan = StanWyjazdow(baza, 'uid');
    await stan.wczytaj();
    final w = Wyjazd(
      id: 999,
      nazwa: 'A',
      cel: 'B',
      poczatek: DateTime(2027),
      koniec: DateTime(2027),
    );
    final kopia = stan.kopia(w)..nazwa = 'C';
    expect(await stan.zmien(w, kopia), isFalse);
    expect(w.nazwa, 'A');
    expect(stan.blad, isNotNull);
    stan.dispose();
    await baza.zamknij();
  });

  test('Izolacja kont i zapis prognozy', () async {
    final baza = BazaDanych(
      factory: databaseFactoryFfi,
      sciezka: inMemoryDatabasePath,
    );
    final wyjazd = Wyjazd(
      nazwa: 'Prywatny',
      cel: 'Cel',
      poczatek: DateTime(2027),
      koniec: DateTime(2027),
    );
    wyjazd.id = await baza.zapisz(wyjazd, 'a');
    expect(await baza.pobierz('b'), isEmpty);
    await expectLater(baza.zapisz(wyjazd, 'b'), throwsStateError);
    await baza.usun(wyjazd.id!, 'b');
    expect(await baza.pobierz('a'), hasLength(1));
    await baza.zapiszPrognoze(wyjazd.id!, 'a', {'pary': []});
    expect(await baza.pobierzPrognoze(wyjazd.id!, 'b'), isNull);
    expect(
      (await baza.pobierzPrognoze(wyjazd.id!, 'a'))!['pobrano'],
      isNotNull,
    );
    await expectLater(
      baza.zapiszPrognoze(wyjazd.id!, 'b', {}),
      throwsStateError,
    );
    await baza.usun(wyjazd.id!, 'a');
    expect(await (await baza.baza).query('prognozy'), isEmpty);
    await baza.zamknij();
  });

  test('Migracja zachowuje dane bez przypisania kontu', () async {
    final factory = databaseFactoryFfi;
    final sciezka = '${await factory.getDatabasesPath()}/migracja_${DateTime.now().microsecondsSinceEpoch}.db';
    final stara = await factory.openDatabase(sciezka, options: OpenDatabaseOptions(version: 1, onCreate: (db, version) async {
      await db.execute('CREATE TABLE wyjazdy (id INTEGER PRIMARY KEY, uzytkownik_id TEXT, nazwa TEXT NOT NULL, cel TEXT NOT NULL, poczatek TEXT NOT NULL, koniec TEXT NOT NULL)');
      await db.execute('CREATE TABLE lokalizacje (wyjazd_id INTEGER PRIMARY KEY REFERENCES wyjazdy(id) ON DELETE CASCADE, nazwa TEXT NOT NULL, szerokosc REAL NOT NULL, dlugosc REAL NOT NULL)');
      await db.execute('CREATE TABLE przedmioty (id INTEGER PRIMARY KEY, wyjazd_id INTEGER NOT NULL REFERENCES wyjazdy(id) ON DELETE CASCADE, nazwa TEXT NOT NULL, kategoria TEXT NOT NULL, spakowany INTEGER NOT NULL)');
      await db.insert('wyjazdy', {'nazwa': 'Stary', 'cel': 'Cel', 'poczatek': '2027-01-01', 'koniec': '2027-01-01'});
    }));
    await stara.close();
    final baza = BazaDanych(factory: factory, sciezka: sciezka);
    expect(await baza.pobierz('nowe-konto'), isEmpty);
    final dane = await (await baza.baza).query('wyjazdy');
    expect(dane.single['uzytkownik_id'], isNull);
    expect(dane.single['nazwa'], 'Stary');
    await baza.zamknij();
    await factory.deleteDatabase(sciezka);
  });
}
