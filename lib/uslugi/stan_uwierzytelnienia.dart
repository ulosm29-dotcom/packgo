import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StanUwierzytelnienia extends ChangeNotifier {
  StanUwierzytelnienia(this.auth);
  final FirebaseAuth auth;
  bool ladowanie = false;
  String? blad;
  bool _zamkniety = false;

  @override
  void dispose() {
    _zamkniety = true;
    super.dispose();
  }

  Future<void> wykonaj(
    String email,
    String haslo, {
    required bool rejestracja,
  }) async {
    ladowanie = true;
    blad = null;
    if (!_zamkniety) notifyListeners();
    try {
      if (rejestracja) {
        await auth.createUserWithEmailAndPassword(
          email: email,
          password: haslo,
        );
      } else {
        await auth.signInWithEmailAndPassword(email: email, password: haslo);
      }
    } on FirebaseAuthException catch (e) {
      blad = switch (e.code) {
        'invalid-email' => 'Nieprawidłowy adres e-mail.',
        'email-already-in-use' => 'Ten adres e-mail jest już używany.',
        'weak-password' => 'Hasło jest zbyt słabe.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Nieprawidłowy e-mail lub hasło.',
        'user-disabled' => 'To konto zostało zablokowane.',
        'too-many-requests' => 'Zbyt wiele prób. Spróbuj ponownie później.',
        'network-request-failed' =>
          'Brak połączenia z internetem. Spróbuj ponownie.',
        _ => 'Nie udało się uwierzytelnić. Spróbuj ponownie.',
      };
    } catch (_) {
      blad = 'Wystąpił błąd. Spróbuj ponownie.';
    } finally {
      ladowanie = false;
      if (!_zamkniety) notifyListeners();
    }
  }

  Future<void> wyloguj() => auth.signOut();
}
