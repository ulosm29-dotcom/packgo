import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/uslugi/blad_api.dart';
import 'package:packgo/uslugi/usluga_gps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const kanal = MethodChannel('flutter.baseflow.com/geolocator');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(kanal, null));

  test(
    'Jednorazowy odczyt zwraca współrzędne bez internetu i strumienia',
    () async {
      final wywolania = <String>[];
      messenger.setMockMethodCallHandler(kanal, (call) async {
        wywolania.add(call.method);
        if (call.method == 'isLocationServiceEnabled') return true;
        if (call.method == 'checkPermission') return 2;
        if (call.method == 'getCurrentPosition') {
          return {
            'latitude': 52.23,
            'longitude': 21.01,
            'timestamp': 1700000000000,
            'accuracy': 10.0,
            'altitude': 0.0,
            'heading': 0.0,
            'speed': 0.0,
            'speed_accuracy': 0.0,
          };
        }
        fail('Nieoczekiwane wywołanie: ${call.method}');
      });
      final miejsce = await UslugaGps().pobierz();
      expect(miejsce.szerokosc, 52.23);
      expect(miejsce.dlugosc, 21.01);
      expect(wywolania.where((x) => x == 'getCurrentPosition'), hasLength(1));
    },
  );

  testWidgets('Przekroczenie czasu GPS ma polski komunikat', (tester) async {
    messenger.setMockMethodCallHandler(kanal, (call) async {
      if (call.method == 'isLocationServiceEnabled') return true;
      if (call.method == 'checkPermission') return 2;
      return Completer<Map<String, dynamic>>().future;
    });
    final wynik = expectLater(
      UslugaGps().pobierz(),
      throwsA(
        isA<BladApi>().having(
          (e) => e.komunikat,
          'komunikat',
          contains('czas'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 21));
    await wynik;
  });

  test('Wyłączona lokalizacja nie uruchamia odczytu GPS', () async {
    final wywolania = <String>[];
    messenger.setMockMethodCallHandler(kanal, (call) async {
      wywolania.add(call.method);
      if (call.method == 'isLocationServiceEnabled') return false;
      fail('Nie powinno być odczytu pozycji');
    });
    await expectLater(UslugaGps().pobierz(), throwsA(isA<BladApi>()));
    expect(wywolania, ['isLocationServiceEnabled']);
  });

  for (final uprawnienie in [0, 1]) {
    test('Odmowa uprawnień $uprawnienie nie uruchamia GPS', () async {
      final wywolania = <String>[];
      messenger.setMockMethodCallHandler(kanal, (call) async {
        wywolania.add(call.method);
        if (call.method == 'isLocationServiceEnabled') return true;
          if (call.method == 'checkPermission' ||
              call.method == 'requestPermission') {
          return uprawnienie;
          }
        fail('Nie powinno być odczytu pozycji');
      });
      await expectLater(UslugaGps().pobierz(), throwsA(isA<BladApi>()));
      expect(wywolania, isNot(contains('getCurrentPosition')));
    });
  }
}
