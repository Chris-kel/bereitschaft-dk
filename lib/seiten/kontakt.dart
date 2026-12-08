import 'package:material_ui/material_ui.dart';

import '../hilfen.dart';

class KontaktSeite extends StatelessWidget {
  const KontaktSeite({super.key});

  ListTile _link(IconData icon, String text, String url) => ListTile(
        leading: Icon(icon, color: rot),
        title: Text(text, style: const TextStyle(color: rot)),
        onTap: () => oeffnen(url),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kontakt', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: rot,
            margin: const EdgeInsets.only(bottom: 16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => oeffnen('tel:112'),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notruf', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                          Text('Rettungsdienst und Feuerwehr', style: TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                    Text('112', style: TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          Abschnitt(titel: 'Bereitschaftsleitung', kinder: [
            const ListTile(title: Text('Kell Christopher')),
            _link(Icons.mail_outline, 'bereitschaft-doki@drk-lausitz.de', 'mailto:bereitschaft-doki@drk-lausitz.de'),
          ]),
          Abschnitt(titel: 'Vorstand Ortsverband', kinder: [
            const ListTile(title: Text('Kathrin Becker-Kell')),
            _link(Icons.phone_outlined, '0171 6898476', 'tel:01716898476'),
            _link(Icons.mail_outline, 'vorstand-doki@drk-lausitz.de', 'mailto:vorstand-doki@drk-lausitz.de'),
          ]),
          Abschnitt(titel: 'DRK-Kreisverband Lausitz e. V.', kinder: [
            const ListTile(title: Text('Puschkinstraße 2\n01968 Senftenberg')),
            _link(Icons.phone_outlined, '03573 80941 0', 'tel:03573809410'),
          ]),
        ],
      ),
    );
  }
}
