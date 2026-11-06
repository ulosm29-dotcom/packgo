import 'package:flutter/material.dart';
import 'modele/przedmiot_pakowania.dart';
import 'modele/wyjazd.dart';

// Format daty: 06.11.2026.
String formatujDate(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}.${data.month.toString().padLeft(2, '0')}.${data.year}';

int dniDo(DateTime data) =>
    DateUtils.dateOnly(data).difference(DateUtils.dateOnly(DateTime.now())).inDays;

String opisTerminu(Wyjazd wyjazd) {
  final dni = dniDo(wyjazd.poczatek);
  if (dni > 0) return dni == 1 ? 'Za 1 dzień' : 'Za $dni dni';
  if (dni == 0) return 'Wyjazd dzisiaj';
  return dniDo(wyjazd.koniec) >= 0 ? 'Wyjazd trwa' : 'Wyjazd zakończony';
}

// Tylko dane pokazowe do zaprojektowania UI.
List<PrzedmiotPakowania> przykladowePrzedmioty(int ile, int spakowanych) {
  const lista = <(String, String)>[
    ('Dowód osobisty', 'Dokumenty'),
    ('Portfel', 'Dokumenty'),
    ('Bilety lub rezerwacje', 'Dokumenty'),
    ('Telefon', 'Elektronika'),
    ('Ładowarka', 'Elektronika'),
    ('Powerbank', 'Elektronika'),
    ('Słuchawki', 'Elektronika'),
    ('Koszulki', 'Ubrania'),
    ('Spodnie', 'Ubrania'),
    ('Bielizna', 'Ubrania'),
    ('Skarpetki', 'Ubrania'),
    ('Bluza', 'Ubrania'),
    ('Kurtka', 'Ubrania'),
    ('Piżama', 'Ubrania'),
    ('Szczoteczka', 'Higiena'),
    ('Pasta do zębów', 'Higiena'),
    ('Szampon', 'Higiena'),
    ('Ręcznik', 'Higiena'),
    ('Leki osobiste', 'Inne'),
    ('Butelka na wodę', 'Inne'),
  ];
  return List.generate(
    ile < 0 ? 0 : (ile > lista.length ? lista.length : ile),
    (i) => PrzedmiotPakowania(
      lista[i].$1,
      lista[i].$2,
      spakowany: i < spakowanych,
    ),
  );
}
