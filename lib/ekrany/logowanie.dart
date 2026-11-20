import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../komponenty/wspolne.dart';
import '../uslugi/stan_uwierzytelnienia.dart';

class EkranLogowania extends StatefulWidget {
  const EkranLogowania({super.key});
  @override
  State<EkranLogowania> createState() => _EkranLogowaniaState();
}

class _EkranLogowaniaState extends State<EkranLogowania> {
  final formularz = GlobalKey<FormState>();
  final email = TextEditingController();
  final haslo = TextEditingController();
  bool rejestracja = false;
  @override
  void dispose() {
    email.dispose();
    haslo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stan = context.watch<StanUwierzytelnienia>();
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/packgo_ikona.png',
              width: 32,
              height: 32,
              cacheWidth: 96,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 10),
            const Text('PackGo'),
          ],
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: Krajobraz()),
          Positioned.fill(
            child: ColoredBox(color: tlo.withValues(alpha: 0.88)),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: BialaKarta(
                  dziecko: Form(
                    key: formularz,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Zaplanuj. Spakuj. Ruszaj.',
                          style: TextStyle(color: tekstPomocniczy),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          rejestracja ? 'Utwórz konto' : 'Zaloguj się',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              v == null ||
                                  !RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(v.trim())
                              ? 'Podaj poprawny adres e-mail.'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: haslo,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Hasło',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.length < 6
                              ? 'Hasło musi mieć co najmniej 6 znaków.'
                              : null,
                        ),
                        if (stan.blad != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            stan.blad!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: stan.ladowanie
                              ? null
                              : () {
                                  if (formularz.currentState!.validate()) {
                                    stan.wykonaj(
                                      email.text.trim(),
                                      haslo.text,
                                      rejestracja: rejestracja,
                                    );
                                  }
                                },
                          child: stan.ladowanie
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  rejestracja
                                      ? 'Zarejestruj się'
                                      : 'Zaloguj się',
                                ),
                        ),
                        TextButton(
                          onPressed: stan.ladowanie
                              ? null
                              : () => setState(() {
                                  rejestracja = !rejestracja;
                                  stan.blad = null;
                                }),
                          child: Text(
                            rejestracja
                                ? 'Masz już konto? Zaloguj się'
                                : 'Nie masz konta? Zarejestruj się',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
