import 'package:material_ui/material_ui.dart';

import '../daten.dart';
import '../hilfen.dart';
import '../modelle.dart';
import 'fahrzeuge.dart';

class KontoSeite extends StatefulWidget {
  const KontoSeite({super.key});

  @override
  State<KontoSeite> createState() => _KontoSeiteState();
}

class _KontoSeiteState extends State<KontoSeite> {
  late final name = TextEditingController(text: daten.meinName);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konto')),
      body: beobachte(
        () => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Abschnitt(
              titel: 'Angemeldet als',
              kinder: [
                ListTile(
                  leading: const Icon(Icons.account_circle, color: rot),
                  title: Text(daten.meineEmail),
                  subtitle: Text(daten.binVerwalter ? 'Verwalter' : 'Mitglied'),
                ),
              ],
            ),
            Abschnitt(
              titel: 'Dein Name',
              fusszeile: 'So erscheinst du im Dienstplan und in Kontrollberichten.',
              kinder: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: name,
                    decoration: const InputDecoration(hintText: 'Vorname Nachname'),
                  ),
                ),
                ListTile(
                  title: const Text('Namen speichern', style: TextStyle(color: rot)),
                  onTap: () async {
                    if (await daten.meinNameSetzen(name.text.trim()) && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name gespeichert')));
                    }
                  },
                ),
              ],
            ),
            if (daten.binVerwalter)
              Abschnitt(
                kinder: [
                  ListTile(
                    leading: const Icon(Icons.group, color: rot),
                    title: const Text('Mitglieder verwalten'),
                    subtitle: Text('${daten.mitglieder.length} freigeschaltet'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MitgliederSeite())),
                  ),
                ],
              ),
            Abschnitt(
              fusszeile: daten.binVerwalter
                  ? 'Hier landen die abgeschlossenen Fahrzeugkontrollen aller Mitglieder.'
                  : 'Deine abgeschlossenen Kontrollen. Sie gehen automatisch an die Bereitschaftsleitung.',
              kinder: [
                ListTile(
                  leading: const Icon(Icons.assignment_outlined, color: rot),
                  title: Text(daten.binVerwalter ? 'Alle Kontrollberichte' : 'Meine Kontrollberichte'),
                  subtitle: daten.ausstehend.isEmpty
                      ? null
                      : Text('${mehrzahl(daten.ausstehend.length, 'Bericht wartet', 'Berichte warten')} auf Internet'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BerichteSeite())),
                ),
              ],
            ),
            if (daten.hatAlteDaten && daten.binVerwalter)
              Abschnitt(
                titel: 'Daten von diesem Handy',
                fusszeile: 'Aus der Zeit vor dem Server. Einmal hochladen, dann sehen alle sie.',
                kinder: [
                  ListTile(
                    leading: const Icon(Icons.cloud_upload, color: rot),
                    title: Text(
                      '${daten.alteTermine.length} Termine und ${daten.altesMaterial.length} Material hochladen',
                    ),
                    onTap: () async {
                      if (await daten.alteDatenHochladen() && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hochgeladen')));
                      }
                    },
                  ),
                  ListTile(
                    title: const Text('Nicht hochladen, verwerfen', style: TextStyle(color: rot)),
                    onTap: () async {
                      if (await nachfragen(
                        context,
                        'Alte Daten verwerfen?',
                        'Die Termine und das Material von diesem Handy werden nicht hochgeladen.',
                        'Verwerfen',
                      )) {
                        await daten.alteDatenVerwerfen();
                      }
                    },
                  ),
                ],
              ),
            OutlinedButton(
              onPressed: () async {
                await daten.abmelden();
                if (context.mounted) Navigator.popUntil(context, (r) => r.isFirst);
              },
              style: OutlinedButton.styleFrom(foregroundColor: rot, minimumSize: const Size.fromHeight(48)),
              child: const Text('Abmelden'),
            ),
          ],
        ),
      ),
    );
  }
}

class MitgliederSeite extends StatefulWidget {
  const MitgliederSeite({super.key});

  @override
  State<MitgliederSeite> createState() => _MitgliederSeiteState();
}

class _MitgliederSeiteState extends State<MitgliederSeite> {
  final email = TextEditingController();
  final name = TextEditingController();

  Future<void> hinzufuegen() async {
    final e = email.text.trim().toLowerCase();
    if (!e.contains('@')) return;
    if (await daten.mitgliedSpeichern(Mitglied(email: e, name: name.text.trim()))) {
      email.clear();
      name.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mitglieder')),
      body: beobachte(
        () => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Abschnitt(
              titel: 'Freischalten',
              fusszeile:
                  'Die Person legt in der App ein Konto mit genau dieser E-Mail-Adresse an '
                  '(„Neues Konto anlegen“). Die Reihenfolge ist egal.',
              kinder: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'E-Mail-Adresse'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: name,
                    decoration: const InputDecoration(hintText: 'Name (optional)'),
                  ),
                ),
                ListTile(
                  enabled: email.text.contains('@'),
                  leading: Icon(Icons.person_add, color: email.text.contains('@') ? rot : null),
                  title: Text('Freischalten', style: TextStyle(color: email.text.contains('@') ? rot : null)),
                  onTap: hinzufuegen,
                ),
              ],
            ),
            Abschnitt(
              titel: 'Freigeschaltet (${daten.mitglieder.length})',
              kinder: [
                for (final m in daten.mitglieder)
                  ListTile(
                    title: Text(m.name.isEmpty ? m.email : m.name),
                    subtitle: Text(
                      m.name.isEmpty
                          ? (m.verwalter ? 'Verwalter' : 'Mitglied')
                          : '${m.email}${m.verwalter ? ' · Verwalter' : ''}',
                    ),
                    trailing: m.email == daten.meineEmail
                        ? const Text('Du', style: TextStyle(color: Colors.black45))
                        : PopupMenuButton<String>(
                            onSelected: (w) async {
                              if (w == 'verwalter') {
                                await daten.mitgliedSpeichern(
                                  Mitglied(email: m.email, name: m.name, verwalter: !m.verwalter),
                                );
                              } else if (w == 'entfernen' &&
                                  await nachfragen(
                                    context,
                                    'Freischaltung entfernen?',
                                    '${m.name.isEmpty ? m.email : m.name} sieht danach keine Termine und kein Material mehr.',
                                    'Entfernen',
                                  )) {
                                await daten.mitgliedEntfernen(m.email);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'verwalter',
                                child: Text(m.verwalter ? 'Kein Verwalter mehr' : 'Zum Verwalter machen'),
                              ),
                              const PopupMenuItem(value: 'entfernen', child: Text('Freischaltung entfernen')),
                            ],
                          ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
