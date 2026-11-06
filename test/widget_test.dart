import 'package:flutter_test/flutter_test.dart';
import 'package:packgo/main.dart';

// Prosty test sprawdzający otwarcie ekranu głównego.
void main() {
  testWidgets('PackGo pokazuje listę wyjazdów', (tester) async {
    await tester.pumpWidget(const PackGoApp());
    expect(find.text('Moje wyjazdy'), findsOneWidget);
    expect(find.text('Weekend w górach'), findsOneWidget);
  });
}
