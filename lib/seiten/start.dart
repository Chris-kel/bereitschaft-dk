import 'package:material_ui/material_ui.dart';

import '../daten.dart';
import '../hilfen.dart';
import 'konto.dart';

class StartSeite extends StatelessWidget {
  const StartSeite({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bereitschaft DK', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Konto',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KontoSeite())),
          ),
        ],
      ),
      body: beobachte(() {
        final kommende = daten.termine.where((t) => !istVorbei(t)).toList();
        final naechster = kommende.isEmpty ? null : kommende.first;
        final offen = kommende.skip(1).where((t) => daten.dienst(t.id)?.fehlenLeute ?? false).toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: rot, borderRadius: BorderRadius.circular(16)),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Danke!', style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
                  SizedBox(height: 6),
                  Text(
                    'An alle, die ihre Freizeit für Sanitätsdienste, Übungen und Einsätze geben. '
                    'Ohne euch gäbe es diese Bereitschaft nicht.',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
            const Ueberschrift('Nächster Termin'),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: naechster == null
                    ? const Text('Zurzeit ist kein Termin eingetragen.', style: TextStyle(color: Colors.black54))
                    : TerminKarte(termin: naechster, dienst: daten.dienst(naechster.id)),
              ),
            ),
            if (offen.isNotEmpty) ...[
              const Ueberschrift('Hier fehlen noch Leute'),
              for (final t in offen)
                Card(
                  color: const Color(0xFFFFF1E0),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TerminKarte(termin: t, dienst: daten.dienst(t.id)),
                  ),
                ),
              const Text('Eintragen kannst du dich unter Termine.', style: TextStyle(fontSize: 13, color: Colors.black54)),
            ],
            const Ueberschrift('Das machen wir'),
            const _Leistung(
              titel: 'Sanitätsdienst',
              text: 'Wir sichern Feste, Turniere und Sportveranstaltungen ab, mit Sanitätszelt, Notfallrucksack und Funk.',
              symbol: Icons.medical_services,
            ),
            const _Leistung(
              titel: 'Katastrophenschutz',
              text: 'Mit unseren Fahrzeugen sind wir Teil des Katastrophenschutzes im Land Brandenburg.',
              symbol: Icons.shield,
            ),
            const _Leistung(
              titel: 'Ausbildung und Übungen',
              text: 'Reanimation, Patientenrettung, Zusammenarbeit mit der Feuerwehr: Wir üben regelmäßig gemeinsam.',
              symbol: Icons.groups,
            ),
          ],
        );
      }),
    );
  }
}

class _Leistung extends StatelessWidget {
  final String titel;
  final String text;
  final IconData symbol;
  const _Leistung({required this.titel, required this.text, required this.symbol});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 23, backgroundColor: rot, child: Icon(symbol, color: Colors.white)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titel, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(text, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
