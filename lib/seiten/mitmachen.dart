import 'package:material_ui/material_ui.dart';

import '../hilfen.dart';

class MitmachenSeite extends StatelessWidget {
  const MitmachenSeite({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mitmachen', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Ob Schüler, Berufstätige oder Rentner: Bei uns kann jeder mithelfen. '
            'Vorkenntnisse braucht ihr nicht, die Ausbildung bekommt ihr von uns.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          const _Schritt(1, 'Vorbeikommen', 'Schaut bei einem Dienstabend vorbei und lernt das Team kennen.'),
          const _Schritt(2, 'Erste-Hilfe-Kurs', 'Die Grundlage für alles Weitere, an einem Tag.'),
          const _Schritt(3, 'Sanitätsausbildung',
              'Ihr werdet zur Sanitätshelferin oder zum Sanitätshelfer und später zur Sanitäterin oder zum Sanitäter ausgebildet.'),
          const _Schritt(4, 'Erster Dienst', 'Ihr begleitet erfahrene Kameradinnen und Kameraden beim Sanitätsdienst.'),
          const SizedBox(height: 8),
          Abschnitt(titel: 'Meldet euch', kinder: [
            ListTile(
              leading: const Icon(Icons.mail, color: rot),
              title: const Text('vorstand-doki@drk-lausitz.de', style: TextStyle(color: rot)),
              onTap: () => oeffnen('mailto:vorstand-doki@drk-lausitz.de'),
            ),
            ListTile(
              leading: const Icon(Icons.phone, color: rot),
              title: const Text('0171 6898476', style: TextStyle(color: rot)),
              onTap: () => oeffnen('tel:01716898476'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Schritt extends StatelessWidget {
  final int nummer;
  final String titel;
  final String text;
  const _Schritt(this.nummer, this.titel, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: rot,
            child: Text('$nummer', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titel, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                Text(text, style: const TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
