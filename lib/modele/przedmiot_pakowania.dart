// Jeden przedmiot na liście pakowania.
class PrzedmiotPakowania {
  String nazwa;
  String kategoria;
  bool spakowany;

  PrzedmiotPakowania(
    this.nazwa,
    this.kategoria, {
    this.spakowany = false,
  });
}
