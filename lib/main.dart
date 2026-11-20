import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'uslugi/baza_danych.dart';
import 'uslugi/stan_uwierzytelnienia.dart';
import 'uslugi/stan_wyjazdow.dart';
import 'komponenty/wspolne.dart';
import 'ekrany/lista_wyjazdow.dart';
import 'ekrany/logowanie.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const PackGoApp());
}

class PackGoApp extends StatelessWidget {
  const PackGoApp({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => StanUwierzytelnienia(FirebaseAuth.instance),
    child: MaterialApp(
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
      home: const _Brama(),
    ),
  );
}

class _Brama extends StatelessWidget {
  const _Brama();
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: context.read<StanUwierzytelnienia>().auth.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(child: Text('Nie udało się odczytać sesji.')),
        );
      }
      final user = snapshot.data;
      if (user == null) return const EkranLogowania();
      return SesjaWyjazdow(key: ValueKey(user.uid), uid: user.uid);
    },
  );
}

/// Nawigacja wyjazd?w nale?y do sesji, dzi?ki czemu wszystkie jej trasy
/// dziedzicz? stan w?a?ciwego u?ytkownika i znikaj? po zmianie konta.
class SesjaWyjazdow extends StatefulWidget {
  const SesjaWyjazdow({super.key, required this.uid, this.baza});

  final String uid;
  final BazaDanych? baza;

  @override
  State<SesjaWyjazdow> createState() => _SesjaWyjazdowState();
}

class _SesjaWyjazdowState extends State<SesjaWyjazdow> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<StanWyjazdow>(
    create: (_) =>
        StanWyjazdow(widget.baza ?? BazaDanych(), widget.uid)..wczytaj(),
    child: NavigatorPopHandler<Object?>(
      onPopWithResult: (wynik) => _navigator.currentState!.pop(wynik),
      child: Navigator(
        key: _navigator,
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => const EkranWyjazdow()),
      ),
    ),
  );
}
