import 'package:flutter_test/flutter_test.dart';

import 'package:bereitschaft_dk/hilfen.dart';
import 'package:bereitschaft_dk/modelle.dart';

void main() {
  test('Termin übersteht den Weg zur Datenbank und zurück', () {
    final t = Termin(titel: 'Stadtfest', datum: DateTime(2027, 6, 14), uhrzeit: '09:00', ort: 'Markt', bedarf: 4);
    final row = t.toRow();
    expect(row['datum'], '2027-06-14');
    final zurueck = Termin.fromRow(row);
    expect(zurueck.id, t.id);
    expect(zurueck.datum, DateTime(2027, 6, 14));
    expect(zurueck.bedarf, 4);
  });

  test('UUIDs haben das richtige Format', () {
    final muster = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    for (var i = 0; i < 100; i++) {
      expect(muster.hasMatch(neueUuid()), isTrue);
    }
  });

  test('Ablaufstatus', () {
    expect(ablaufStatus(null), 0);
    expect(ablaufStatus(heute().subtract(const Duration(days: 1))), 2);
    expect(ablaufStatus(heute().add(const Duration(days: 10))), 1);
    expect(ablaufStatus(heute().add(const Duration(days: 60))), 0);
  });

  test('Checkliste unterscheidet KTW und KdoW', () {
    expect(checkliste('KTW 1').any((p) => p.gruppe == 'Patientenraum'), isTrue);
    expect(checkliste('KdoW').any((p) => p.gruppe == 'Ausstattung'), isTrue);
  });
}
