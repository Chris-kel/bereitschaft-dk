import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bereitschaft_dk/daten.dart';
import 'package:bereitschaft_dk/main.dart';

void main() {
  testWidgets('App startet und zeigt die Startseite', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await daten.laden();
    await tester.pumpWidget(const BereitschaftApp());
    expect(find.text('Danke!'), findsOneWidget);
  });
}
