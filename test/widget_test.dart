import 'package:flutter_test/flutter_test.dart';

import 'package:edubus/main.dart';

void main() {
  testWidgets('Affiche le logo et le bouton de connexion', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('edubus'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
