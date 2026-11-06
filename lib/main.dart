import 'package:flutter/material.dart';
import 'komponenty/wspolne.dart';
import 'ekrany/lista_wyjazdow.dart';

// Punkt startowy aplikacji PackGo.
void main() => runApp(const PackGoApp());

class PackGoApp extends StatelessWidget {
  const PackGoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PackGo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: niebieski),
          scaffoldBackgroundColor: tlo,
          appBarTheme: const AppBarThemeData(
            backgroundColor: tlo,
            foregroundColor: tekstGlowny,
            centerTitle: false,
          ),
        ),
        home: const EkranWyjazdow(),
      );
}
