import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../modele/lokalizacja.dart';
import 'blad_api.dart';
import '../pomocnicze.dart';

class UslugaGps {
  Future<Lokalizacja> pobierz() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const BladApi(
          'Lokalizacja jest wyłączona. Włącz ją w ustawieniach urządzenia.',
        );
      }
      var zgoda = await Geolocator.checkPermission();
      if (zgoda == LocationPermission.denied) {
        zgoda = await Geolocator.requestPermission();
      }
      if (zgoda == LocationPermission.deniedForever) {
        throw const BladApi(
          'Brak uprawnień. Zezwól na lokalizację w ustawieniach aplikacji.',
        );
      }
      if (zgoda != LocationPermission.whileInUse &&
          zgoda != LocationPermission.always) {
        throw const BladApi(
          'Nie udzielono uprawnień do lokalizacji. Możesz wybrać start ręcznie.',
        );
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      ).timeout(const Duration(seconds: 20));
      return Lokalizacja(
        nazwa:
            'GPS (${formatujLiczbe(p.latitude, miejsca: 4)}; ${formatujLiczbe(p.longitude, miejsca: 4)})',
        szerokosc: p.latitude,
        dlugosc: p.longitude,
      );
    } on TimeoutException {
      throw const BladApi(
        'Przekroczono czas oczekiwania na GPS. Spróbuj ponownie lub wybierz start ręcznie.',
      );
    } on LocationServiceDisabledException {
      throw const BladApi(
        'Lokalizacja jest wyłączona. Włącz ją w ustawieniach urządzenia.',
      );
    } on PermissionDeniedException {
      throw const BladApi(
        'Brak uprawnień do lokalizacji. Sprawdź ustawienia aplikacji.',
      );
    }
  }
}
