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

  test('Bericht übersteht den Weg zum Server und zurück', () {
    final b = Bericht(
        fahrzeug: 'KTW 1', zeit: DateTime(2026, 12, 9, 17, 30), pruefer: 'Chris', email: 'a@b.de', text: 'OK', maengel: 2);
    final z = Bericht.fromRow(b.toRow());
    expect(z.id, b.id);
    expect(z.zeit, b.zeit);
    expect(z.email, 'a@b.de');
    expect(z.offeneMaengel, isTrue);
    z.erledigt = true;
    expect(z.offeneMaengel, isFalse);
    // Alte Berichte (vor dem Server) bekommen eine gültige UUID
    final alt = Bericht.fromJson({'id': 'abc', 'fahrzeug': 'KdoW', 'zeit': '2026-01-01T10:00:00.000', 'text': 'x'});
    expect(alt.id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4')));
  });
}
