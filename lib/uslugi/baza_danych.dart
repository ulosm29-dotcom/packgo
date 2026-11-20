import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../modele/lokalizacja.dart';
import '../modele/przedmiot_pakowania.dart';
import '../modele/wyjazd.dart';

class BazaDanych {
  BazaDanych({DatabaseFactory? factory, this.sciezka})
    : factory = factory ?? databaseFactory;
  final DatabaseFactory factory;
  final String? sciezka;
  Database? _baza;

  Future<Database> get baza async => _baza ??= await factory.openDatabase(
    sciezka ?? p.join(await factory.getDatabasesPath(), 'packgo.db'),
    options: OpenDatabaseOptions(
      version: 3,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _utworzPrognozy(db);
        if (oldVersion < 3) await _utworzStarty(db);
      },
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _utworzPrognozy(db);
        await _utworzStarty(db);
        await db.execute(
          'CREATE TABLE wyjazdy (id INTEGER PRIMARY KEY, uzytkownik_id TEXT, nazwa TEXT NOT NULL, cel TEXT NOT NULL, poczatek TEXT NOT NULL, koniec TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE lokalizacje (wyjazd_id INTEGER PRIMARY KEY REFERENCES wyjazdy(id) ON DELETE CASCADE, nazwa TEXT NOT NULL, szerokosc REAL NOT NULL, dlugosc REAL NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE przedmioty (id INTEGER PRIMARY KEY, wyjazd_id INTEGER NOT NULL REFERENCES wyjazdy(id) ON DELETE CASCADE, nazwa TEXT NOT NULL, kategoria TEXT NOT NULL, spakowany INTEGER NOT NULL CHECK(spakowany IN (0, 1)))',
        );
      },
    ),
  );

  static Future<void> _utworzStarty(Database db) async {
    await db.execute(
      'CREATE TABLE starty (wyjazd_id INTEGER PRIMARY KEY REFERENCES wyjazdy(id) ON DELETE CASCADE, nazwa TEXT NOT NULL, szerokosc REAL NOT NULL, dlugosc REAL NOT NULL)',
    );
  }

  static Future<void> _utworzPrognozy(Database db) async {
    await db.execute(
      'CREATE TABLE prognozy (wyjazd_id INTEGER PRIMARY KEY REFERENCES wyjazdy(id) ON DELETE CASCADE, dane TEXT NOT NULL, pobrano TEXT NOT NULL)',
    );
  }

  Future<List<Wyjazd>> pobierz(String uid) async {
    final db = await baza;
    final wiersze = await db.query(
      'wyjazdy',
      where: 'uzytkownik_id = ?',
      whereArgs: [uid],
      orderBy: 'id',
    );
    final lokalizacje = await db.query('lokalizacje');
    final starty = await db.query('starty');
    final przedmioty = await db.query('przedmioty', orderBy: 'id');
    return wiersze.map((w) {
      final id = w['id'] as int;
      final miejsca = lokalizacje.where((l) => l['wyjazd_id'] == id);
      final l = miejsca.isEmpty ? null : miejsca.first;
      final start = starty.where((s) => s['wyjazd_id'] == id).firstOrNull;
      return Wyjazd(
        id: id,
        uzytkownikId: w['uzytkownik_id'] as String?,
        nazwa: w['nazwa'] as String,
        cel: w['cel'] as String,
        poczatek: DateTime.parse(w['poczatek'] as String),
        koniec: DateTime.parse(w['koniec'] as String),
        lokalizacjaDocelowa: l == null
            ? null
            : Lokalizacja(
                nazwa: l['nazwa'] as String,
                szerokosc: (l['szerokosc'] as num).toDouble(),
                dlugosc: (l['dlugosc'] as num).toDouble(),
              ),
        miejsceStartu: start == null
            ? null
            : Lokalizacja(
                nazwa: start['nazwa'] as String,
                szerokosc: (start['szerokosc'] as num).toDouble(),
                dlugosc: (start['dlugosc'] as num).toDouble(),
              ),
        przedmioty: przedmioty
            .where((x) => x['wyjazd_id'] == id)
            .map(
              (x) => PrzedmiotPakowania(
                x['nazwa'] as String,
                x['kategoria'] as String,
                spakowany: x['spakowany'] == 1,
              ),
            )
            .toList(),
      );
    }).toList();
  }

  Future<int> zapisz(Wyjazd w, String uid) async {
    final db = await baza;
    return db.transaction((tx) async {
      final dane = <String, Object?>{
        'uzytkownik_id': uid,
        'nazwa': w.nazwa,
        'cel': w.cel,
        'poczatek': w.poczatek.toIso8601String(),
        'koniec': w.koniec.toIso8601String(),
      };
      final int id;
      if (w.id == null) {
        id = await tx.insert('wyjazdy', dane);
      } else {
        id = w.id!;
        final liczba = await tx.update(
          'wyjazdy',
          dane,
          where: 'id = ? AND uzytkownik_id = ?',
          whereArgs: [id, uid],
        );
        if (liczba != 1) throw StateError('Nie znaleziono wyjazdu');
        final stare = await tx.query(
          'lokalizacje',
          where: 'wyjazd_id = ?',
          whereArgs: [id],
        );
        final lokalizacja = w.lokalizacjaDocelowa;
        final poprzednia = stare.isEmpty ? null : stare.first;
        final zmianaMiejsca =
            (poprzednia == null) != (lokalizacja == null) ||
            (poprzednia != null &&
                lokalizacja != null &&
                (poprzednia['szerokosc'] != lokalizacja.szerokosc ||
                    poprzednia['dlugosc'] != lokalizacja.dlugosc));
        final cache = await tx.query(
          'prognozy',
          where: 'wyjazd_id = ?',
          whereArgs: [id],
        );
        final starty = await tx.query(
          'starty',
          where: 'wyjazd_id = ?',
          whereArgs: [id],
        );
        final start = starty.firstOrNull;
        final nowy = w.miejsceStartu;
        final zmianaStartu =
            (start == null) != (nowy == null) ||
            (start != null &&
                nowy != null &&
                (start['szerokosc'] != nowy.szerokosc ||
                    start['dlugosc'] != nowy.dlugosc));
        final danePrognozy = cache.isEmpty
            ? null
            : jsonDecode(cache.first['dane'] as String);
        if (zmianaStartu ||
            zmianaMiejsca ||
            (cache.isNotEmpty &&
                (danePrognozy['poczatek'] != w.poczatek.toIso8601String() ||
                    danePrognozy['koniec'] != w.koniec.toIso8601String()))) {
          await tx.delete('prognozy', where: 'wyjazd_id = ?', whereArgs: [id]);
        }
        await tx.delete('lokalizacje', where: 'wyjazd_id = ?', whereArgs: [id]);
        await tx.delete('przedmioty', where: 'wyjazd_id = ?', whereArgs: [id]);
      }
      await tx.delete('starty', where: 'wyjazd_id = ?', whereArgs: [id]);
      final start = w.miejsceStartu;
      if (start != null) {
        await tx.insert('starty', {
          'wyjazd_id': id,
          'nazwa': start.nazwa,
          'szerokosc': start.szerokosc,
          'dlugosc': start.dlugosc,
        });
      }
      final l = w.lokalizacjaDocelowa;
      if (l != null) {
        await tx.insert('lokalizacje', {
          'wyjazd_id': id,
          'nazwa': l.nazwa,
          'szerokosc': l.szerokosc,
          'dlugosc': l.dlugosc,
        });
      }
      for (final przedmiot in w.przedmioty) {
        await tx.insert('przedmioty', {
          'wyjazd_id': id,
          'nazwa': przedmiot.nazwa,
          'kategoria': przedmiot.kategoria,
          'spakowany': przedmiot.spakowany ? 1 : 0,
        });
      }
      return id;
    });
  }

  Future<void> usun(int id, String uid) async => (await baza).delete(
    'wyjazdy',
    where: 'id = ? AND uzytkownik_id = ?',
    whereArgs: [id, uid],
  );

  Future<void> zapiszPrognoze(
    int id,
    String uid,
    Map<String, dynamic> dane,
  ) async {
    final db = await baza;
    await db.transaction((tx) async {
      final wlasciciel = await tx.query(
        'wyjazdy',
        columns: ['id'],
        where: 'id = ? AND uzytkownik_id = ?',
        whereArgs: [id, uid],
      );
      if (wlasciciel.isEmpty) throw StateError('Nie znaleziono wyjazdu');
      await tx.insert('prognozy', {
        'wyjazd_id': id,
        'dane': jsonEncode(dane),
        'pobrano': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<Map<String, dynamic>?> pobierzPrognoze(int id, String uid) async {
    final rows = await (await baza).rawQuery(
      'SELECT p.dane, p.pobrano FROM prognozy p JOIN wyjazdy w ON w.id = p.wyjazd_id WHERE w.id = ? AND w.uzytkownik_id = ?',
      [id, uid],
    );
    if (rows.isEmpty) return null;
    return {
      ...jsonDecode(rows.first['dane'] as String) as Map<String, dynamic>,
      'pobrano': rows.first['pobrano'],
    };
  }

  Future<void> zamknij() async {
    await _baza?.close();
    _baza = null;
  }
}
