import 'package:flutter/material.dart';
import '../modele/wyjazd.dart';

// Wspólna kolorystyka całej aplikacji.
const niebieski = Color(0xFF2563EB);
const tlo = Color(0xFFF5F7FB);
const tekstGlowny = Color(0xFF1F2937);
const tekstPomocniczy = Color(0xFF6B7280);

class BialaKarta extends StatelessWidget {
  final Widget dziecko;
  const BialaKarta({super.key, required this.dziecko});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: dziecko,
      );
}

class TytulSekcji extends StatelessWidget {
  final String tekst;
  const TytulSekcji(this.tekst, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(tekst,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      );
}

class PasekPostepu extends StatelessWidget {
  final Wyjazd wyjazd;
  const PasekPostepu({super.key, required this.wyjazd});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Postęp pakowania'),
            Text('${(wyjazd.postep * 100).round()}%',
                style: const TextStyle(
                    color: niebieski, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 9),
          LinearProgressIndicator(
            value: wyjazd.postep,
            minHeight: 9,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: const Color(0xFFE5E7EB),
            color: niebieski,
          ),
          const SizedBox(height: 7),
          Text(
            '${wyjazd.liczbaSpakowanych} z ${wyjazd.przedmioty.length} rzeczy spakowanych',
            style: const TextStyle(color: tekstPomocniczy, fontSize: 12),
          ),
        ],
      );
}
