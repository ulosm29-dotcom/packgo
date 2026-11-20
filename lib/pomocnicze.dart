import 'package:flutter/material.dart';
import 'modele/wyjazd.dart';

// Format daty: 06.11.2026.
String formatujDate(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}.${data.month.toString().padLeft(2, '0')}.${data.year}';

int dniDo(DateTime data) => DateUtils.dateOnly(
  data,
).difference(DateUtils.dateOnly(DateTime.now())).inDays;

String opisTerminu(Wyjazd wyjazd) {
  final dni = dniDo(wyjazd.poczatek);
  if (dni > 0) return dni == 1 ? 'Za 1 dzień' : 'Za $dni dni';
  if (dni == 0) return 'Wyjazd dzisiaj';
  return dniDo(wyjazd.koniec) >= 0 ? 'Wyjazd trwa' : 'Wyjazd zakończony';
}

// Wartości prezentowane użytkownikowi mają polski separator dziesiętny.
String formatujLiczbe(num liczba, {int miejsca = 1}) =>
    liczba.toStringAsFixed(miejsca).replaceAll('.', ',');
