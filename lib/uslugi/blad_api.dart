// Komunikaty błędów, które można bezpośrednio pokazać użytkownikowi.
class BladApi implements Exception {
  final String komunikat;
  const BladApi(this.komunikat);

  @override
  String toString() => komunikat;
}

// Brak połączenia lub błąd połączenia sieciowego.
class BladPolaczenia extends BladApi {
  const BladPolaczenia()
      : super('Brak połączenia z internetem lub problem z siecią.');
}
