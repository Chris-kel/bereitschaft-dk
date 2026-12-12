import 'dart:math';

import 'package:flutter/services.dart';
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
              kinder: [
                ListTile(
                  leading: const Icon(Icons.event_available, color: rot),
                  title: const Text('Push bei neuen Terminen'),
                  subtitle: const Text('Benachrichtigung, sobald ein Termin eingetragen wird'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TerminPushSeite())),
                ),
              ],
            ),
            if (daten.binVerwalter)
              Abschnitt(
                kinder: [
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined, color: rot),
                    title: const Text('Push bei Mängeln'),
                    subtitle: const Text('Sofort Bescheid bekommen, wenn ein Mangel gemeldet wird'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PushSeite())),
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
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Version ${String.fromEnvironment('VERSION', defaultValue: 'lokal')}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black45),
              ),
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

/// Einrichtung der Push-Benachrichtigungen über die App „ntfy“
class PushSeite extends StatefulWidget {
  const PushSeite({super.key});

  @override
  State<PushSeite> createState() => _PushSeiteState();
}

class _PushSeiteState extends State<PushSeite> {
  bool laedt = true;
  String? thema;

  @override
  void initState() {
    super.initState();
    _laden();
  }

  Future<void> _laden() async {
    final t = await daten.pushThema();
    if (!mounted) return;
    setState(() {
      thema = t;
      laedt = false;
    });
  }

  /// Ein langer Zufallsname – wer ihn nicht kennt, bekommt keine Nachrichten
  String _neuesThema() {
    const zeichen = 'abcdefghijkmnpqrstuvwxyz23456789';
    final z = Random.secure();
    return 'bereitschaft-dk-${List.generate(24, (_) => zeichen[z.nextInt(zeichen.length)]).join()}';
  }

  Future<void> _setzen(String? t) async {
    setState(() => laedt = true);
    await daten.pushThemaSetzen(t);
    await _laden();
  }

  void _melden(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final t = thema;
    return Scaffold(
      appBar: AppBar(title: const Text('Push bei Mängeln')),
      body: laedt
          ? const Center(child: CircularProgressIndicator(color: rot))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (t == null)
                  Abschnitt(
                    fusszeile:
                        'Die Nachrichten kommen über die kostenlose App „ntfy“ (für iPhone und Android). '
                        'Sie enthalten nur Fahrzeug, Anzahl der Mängel und den Namen des Prüfers.',
                    kinder: [
                      ListTile(
                        leading: const Icon(Icons.notifications_active, color: rot),
                        title: const Text('Push einrichten', style: TextStyle(color: rot)),
                        onTap: () => _setzen(_neuesThema()),
                      ),
                    ],
                  )
                else ...[
                  Abschnitt(
                    titel: '1. App „ntfy“ installieren',
                    kinder: [
                      ListTile(
                        leading: const Icon(Icons.phone_iphone),
                        title: const Text('Für iPhone (App Store)'),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => oeffnen('https://apps.apple.com/app/ntfy/id1625396347'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.android),
                        title: const Text('Für Android (Play Store)'),
                        trailing: const Icon(Icons.open_in_new),
                        onTap: () => oeffnen('https://play.google.com/store/apps/details?id=io.heckel.ntfy'),
                      ),
                    ],
                  ),
                  Abschnitt(
                    titel: '2. Thema abonnieren',
                    fusszeile:
                        'In ntfy auf „+“ tippen, das Thema einfügen und „Subscribe“ tippen. Mitteilungen erlauben, '
                        'wenn ntfy fragt. Das Thema ist wie ein Passwort: Gib es nur an Verwalter weiter.',
                    kinder: [
                      ListTile(
                        title: SelectableText(t, style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
                      ),
                      ListTile(
                        leading: const Icon(Icons.copy, color: rot),
                        title: const Text('Thema kopieren', style: TextStyle(color: rot)),
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: t));
                          _melden('Kopiert');
                        },
                      ),
                    ],
                  ),
                  Abschnitt(
                    titel: '3. Ausprobieren',
                    kinder: [
                      ListTile(
                        leading: const Icon(Icons.send, color: rot),
                        title: const Text('Test-Benachrichtigung senden', style: TextStyle(color: rot)),
                        onTap: () async {
                          if (await daten.pushTest()) _melden('Gesendet – sie sollte gleich auf dem Handy erscheinen.');
                        },
                      ),
                    ],
                  ),
                  Abschnitt(
                    titel: 'Verwalten',
                    kinder: [
                      ListTile(
                        title: const Text('Neues Thema erzeugen'),
                        subtitle: const Text('Falls das alte in falsche Hände geraten ist. Danach neu abonnieren.'),
                        onTap: () async {
                          if (await nachfragen(
                            context,
                            'Neues Thema?',
                            'Das alte Thema bekommt keine Nachrichten mehr. Alle Verwalter müssen das neue abonnieren.',
                            'Neu erzeugen',
                          )) {
                            await _setzen(_neuesThema());
                          }
                        },
                      ),
                      ListTile(
                        title: const Text('Push ausschalten', style: TextStyle(color: rot)),
                        onTap: () async {
                          if (await nachfragen(
                            context,
                            'Push ausschalten?',
                            'Es werden keine Nachrichten mehr gesendet.',
                            'Ausschalten',
                          )) {
                            await _setzen(null);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

/// Push bei neuen Terminen: jedes Mitglied abonniert das gemeinsame Thema in ntfy
class TerminPushSeite extends StatefulWidget {
  const TerminPushSeite({super.key});

  @override
  State<TerminPushSeite> createState() => _TerminPushSeiteState();
}

class _TerminPushSeiteState extends State<TerminPushSeite> {
  bool laedt = true;
  String? thema;

  @override
  void initState() {
    super.initState();
    _laden();
  }

  Future<void> _laden() async {
    final t = await daten.termineThema();
    if (!mounted) return;
    setState(() {
      thema = t;
      laedt = false;
    });
  }

  void _melden(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final t = thema;
    return Scaffold(
      appBar: AppBar(title: const Text('Push bei neuen Terminen')),
      body: laedt
          ? const Center(child: CircularProgressIndicator(color: rot))
          : t == null
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Keine Verbindung zum Server. Bitte später noch einmal versuchen.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Abschnitt(
                  titel: '1. App „ntfy“ installieren',
                  fusszeile: 'Kostenlos, ohne Anmeldung. Darüber kommen die Benachrichtigungen.',
                  kinder: [
                    ListTile(
                      leading: const Icon(Icons.phone_iphone),
                      title: const Text('Für iPhone (App Store)'),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => oeffnen('https://apps.apple.com/app/ntfy/id1625396347'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.android),
                      title: const Text('Für Android (Play Store)'),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => oeffnen('https://play.google.com/store/apps/details?id=io.heckel.ntfy'),
                    ),
                  ],
                ),
                Abschnitt(
                  titel: '2. Thema abonnieren',
                  fusszeile:
                      'Thema kopieren, in ntfy auf „+“ tippen, einfügen und „Subscribe“ tippen. '
                      'Mitteilungen erlauben, wenn ntfy fragt. Das Thema nur innerhalb der Bereitschaft weitergeben.',
                  kinder: [
                    ListTile(
                      title: SelectableText(t, style: const TextStyle(fontFamily: 'monospace', fontSize: 14)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.copy, color: rot),
                      title: const Text('Thema kopieren', style: TextStyle(color: rot)),
                      onTap: () async {
                        await Clipboard.setData(ClipboardData(text: t));
                        _melden('Kopiert – jetzt in ntfy einfügen');
                      },
                    ),
                  ],
                ),
                if (daten.binVerwalter)
                  Abschnitt(
                    titel: 'Verwalten',
                    fusszeile: 'Der Test geht an alle, die das Thema abonniert haben.',
                    kinder: [
                      ListTile(
                        leading: const Icon(Icons.send, color: rot),
                        title: const Text('Test-Benachrichtigung senden', style: TextStyle(color: rot)),
                        onTap: () async {
                          if (await nachfragen(
                            context,
                            'Test senden?',
                            'Alle Mitglieder, die das Thema abonniert haben, bekommen die Test-Nachricht.',
                            'Senden',
                          )) {
                            if (await daten.termineTest()) _melden('Gesendet');
                          }
                        },
                      ),
                      ListTile(
                        title: const Text('Neues Thema erzeugen'),
                        subtitle: const Text(
                          'Falls das alte in falsche Hände geraten ist. Danach müssen alle neu abonnieren.',
                        ),
                        onTap: () async {
                          if (await nachfragen(
                            context,
                            'Neues Thema?',
                            'Das alte Thema bekommt keine Nachrichten mehr. Alle Mitglieder müssen das neue abonnieren.',
                            'Neu erzeugen',
                          )) {
                            setState(() => laedt = true);
                            await daten.termineThemaErneuern();
                            await _laden();
                          }
                        },
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
