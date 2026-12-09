import 'package:material_ui/material_ui.dart';

import '../daten.dart';
import '../hilfen.dart';
import '../main.dart' show meldungen;
import '../modelle.dart';

class FahrzeugeSeite extends StatelessWidget {
  const FahrzeugeSeite({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fahrzeuge', style: TextStyle(fontWeight: FontWeight.bold)),
          bottom: const TabBar(
            labelColor: rot,
            indicatorColor: rot,
            tabs: [
              Tab(text: 'Kontrolle'),
              Tab(text: 'Materialliste'),
            ],
          ),
        ),
        body: const TabBarView(children: [KontrolleListe(), MaterialListe()]),
      ),
    );
  }
}

// MARK: Fahrzeugkontrolle

class KontrolleListe extends StatefulWidget {
  const KontrolleListe({super.key});

  @override
  State<KontrolleListe> createState() => _KontrolleListeState();
}

class _KontrolleListeState extends State<KontrolleListe> with AutomaticKeepAliveClientMixin {
  String fahrzeug = fahrzeuge.first;
  final kilometer = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  List<Pruefpunkt> get punkte => daten.kontrolle(fahrzeug);

  String bericht() {
    final zeilen = ['Fahrzeugkontrolle $fahrzeug'];
    if (daten.meinName.isNotEmpty) zeilen.add('Geprüft von: ${daten.meinName}');
    if (kilometer.text.isNotEmpty) zeilen.add('Kilometerstand: ${kilometer.text}');
    final maengel = punkte.where((p) => p.status == 2).toList();
    if (maengel.isEmpty) {
      zeilen.add('Alles in Ordnung, ${punkte.length} Punkte geprüft.');
    } else {
      zeilen.add('${mehrzahl(maengel.length, 'Mangel', 'Mängel')}:');
      for (final p in maengel) {
        zeilen.add('- ${p.text}${p.notiz.isEmpty ? '' : ' – ${p.notiz}'}');
      }
    }
    return zeilen.join('\n');
  }

  void abschliessen() {
    final text = bericht();
    final maengel = punkte.where((p) => p.status == 2).length;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Ergebnis', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFF2F2F7), borderRadius: BorderRadius.circular(12)),
                child: Text(text),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => teilen(text),
                icon: const Icon(Icons.share),
                label: const Text('Bericht teilen'),
                style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(48)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final b = Bericht(
                    fahrzeug: fahrzeug,
                    zeit: DateTime.now(),
                    pruefer: daten.meinName,
                    email: daten.meineEmail,
                    text: text,
                    maengel: maengel,
                  );
                  kilometer.clear();
                  daten.kontrolleNeu(fahrzeug);
                  Navigator.pop(c);
                  final gesendet = await daten.berichtAbgeben(b);
                  meldungen.currentState?.showSnackBar(
                    SnackBar(
                      content: Text(
                        gesendet
                            ? 'Bericht an die Bereitschaftsleitung gesendet'
                            : 'Kein Internet: Der Bericht wird automatisch gesendet, sobald du wieder online bist.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.send),
                style: OutlinedButton.styleFrom(foregroundColor: rot, minimumSize: const Size.fromHeight(48)),
                label: const Text('An Bereitschaftsleitung senden'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return beobachte(() {
      final liste = punkte;
      final geprueft = liste.where((p) => p.status > 0).length;
      final maengel = liste.where((p) => p.status == 2).length;
      final gruppen = <String>[];
      for (final p in liste) {
        if (!gruppen.contains(p.gruppe)) gruppen.add(p.gruppe);
      }
      final letzte = daten.alleBerichte.where((b) => b.fahrzeug == fahrzeug).take(5).toList();

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in fahrzeuge)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: f == fahrzeug,
                      selectedColor: rot,
                      labelStyle: TextStyle(color: f == fahrzeug ? Colors.white : null, fontWeight: FontWeight.w600),
                      showCheckmark: false,
                      onSelected: (_) => setState(() {
                        fahrzeug = f;
                        kilometer.clear();
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Abschnitt(
            kinder: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(
                  daten.meinName.isEmpty ? 'Prüfer: noch kein Name eingetragen' : 'Prüfer: ${daten.meinName}',
                ),
                subtitle: daten.meinName.isEmpty
                    ? const Text('Namen auf der Startseite unter „Konto“ eintragen')
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: kilometer,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Kilometerstand (optional)'),
                ),
              ),
            ],
          ),
          Abschnitt(
            fusszeile: 'Dein Fortschritt wird automatisch gespeichert, auch wenn du die App schließt.',
            kinder: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text('$geprueft von ${liste.length} geprüft'),
                        const Spacer(),
                        if (maengel > 0)
                          Text(
                            mehrzahl(maengel, 'Mangel', 'Mängel'),
                            style: const TextStyle(color: rot, fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: liste.isEmpty ? 0 : geprueft / liste.length,
                      color: rot,
                      backgroundColor: Colors.black12,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          for (final g in gruppen)
            Abschnitt(
              titel: g,
              kinder: [
                for (var i = 0; i < liste.length; i++)
                  if (liste[i].gruppe == g) _PunktZeile(key: ValueKey('$fahrzeug-$i'), punkt: liste[i]),
              ],
            ),
          Abschnitt(
            kinder: [
              ListTile(
                enabled: geprueft == liste.length,
                leading: Icon(Icons.check_circle, color: geprueft == liste.length ? rot : null),
                title: Text('Kontrolle abschließen', style: TextStyle(color: geprueft == liste.length ? rot : null)),
                subtitle: geprueft < liste.length ? const Text('Erst alle Punkte prüfen') : null,
                onTap: abschliessen,
              ),
              ListTile(
                title: const Text('Neu beginnen', style: TextStyle(color: rot)),
                onTap: () async {
                  if (await nachfragen(
                    context,
                    'Kontrolle neu beginnen?',
                    'Alle Häkchen für $fahrzeug werden gelöscht.',
                    'Neu beginnen',
                  )) {
                    kilometer.clear();
                    daten.kontrolleNeu(fahrzeug);
                  }
                },
              ),
            ],
          ),
          if (letzte.isNotEmpty)
            Abschnitt(
              titel: daten.binVerwalter ? 'Letzte Kontrollen $fahrzeug' : 'Deine letzten Kontrollen $fahrzeug',
              kinder: [for (final b in letzte) BerichtZeile(bericht: b)],
            ),
        ],
      );
    });
  }
}

class _PunktZeile extends StatelessWidget {
  final Pruefpunkt punkt;
  const _PunktZeile({super.key, required this.punkt});

  Widget knopf(String text, IconData icon, int wert, Color farbe) {
    final aktiv = punkt.status == wert;
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {
          punkt.status = wert;
          daten.speichern();
        },
        icon: Icon(icon, size: 18),
        label: Text(text),
        style: OutlinedButton.styleFrom(
          foregroundColor: aktiv ? Colors.white : Colors.black54,
          backgroundColor: aktiv ? farbe : null,
          side: BorderSide(color: aktiv ? farbe : Colors.black12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(punkt.text, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              knopf('In Ordnung', Icons.check, 1, gruen),
              const SizedBox(width: 8),
              knopf('Mangel', Icons.close, 2, rot),
            ],
          ),
          if (punkt.status == 2)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextFormField(
                initialValue: punkt.notiz,
                decoration: const InputDecoration(
                  hintText: 'Was ist los? z. B. vorne links wenig Luft',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  punkt.notiz = v;
                  daten.speichern();
                },
              ),
            ),
        ],
      ),
    );
  }
}

class BerichtZeile extends StatelessWidget {
  final Bericht bericht;
  final bool mitFahrzeug;
  const BerichtZeile({super.key, required this.bericht, this.mitFahrzeug = false});

  @override
  Widget build(BuildContext context) {
    final b = bericht;
    final wartet = daten.istAusstehend(b);
    final String zustand;
    final Color farbe;
    if (wartet) {
      zustand = 'Wartet auf Internet';
      farbe = Colors.orange.shade800;
    } else if (b.maengel == 0) {
      zustand = 'Ohne Mängel';
      farbe = gruen;
    } else if (b.erledigt) {
      zustand = '${mehrzahl(b.maengel, 'Mangel', 'Mängel')} · erledigt';
      farbe = gruen;
    } else {
      zustand = mehrzahl(b.maengel, 'Mangel', 'Mängel');
      farbe = rot;
    }
    final wer = b.pruefer.isNotEmpty ? b.pruefer : b.email;
    return ListTile(
      leading: Icon(
        wartet
            ? Icons.cloud_upload_outlined
            : (b.offeneMaengel ? Icons.warning_amber_rounded : Icons.check_circle_outline),
        color: farbe,
      ),
      title: Text(
        mitFahrzeug ? '${b.fahrzeug} · ${zeitText(b.zeit)}' : zeitText(b.zeit),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: zustand,
              style: TextStyle(color: farbe),
            ),
            if (daten.binVerwalter && wer.isNotEmpty) TextSpan(text: ' · $wer'),
          ],
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BerichtSeite(bericht: b))),
    );
  }
}

class BerichtSeite extends StatelessWidget {
  final Bericht bericht;
  const BerichtSeite({super.key, required this.bericht});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(zeitText(bericht.zeit))),
      body: beobachte(() {
        final b = bericht;
        final wartet = daten.istAusstehend(b);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (wartet)
              Card(
                color: const Color(0xFFFFF1E0),
                margin: const EdgeInsets.only(bottom: 16),
                child: const ListTile(
                  leading: Icon(Icons.cloud_upload_outlined),
                  title: Text('Noch nicht gesendet'),
                  subtitle: Text('Der Bericht geht automatisch an die Bereitschaftsleitung, sobald Internet da ist.'),
                ),
              ),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(padding: const EdgeInsets.all(16), child: Text(b.text)),
            ),
            const SizedBox(height: 16),
            if (daten.binVerwalter && !wartet && b.maengel > 0) ...[
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile(
                  title: const Text('Mängel erledigt'),
                  subtitle: Text(b.erledigt ? 'Darum hat sich jemand gekümmert.' : 'Noch offen'),
                  value: b.erledigt,
                  activeThumbColor: rot,
                  onChanged: (v) => daten.berichtErledigt(b, v),
                ),
              ),
              const SizedBox(height: 16),
            ],
            FilledButton.icon(
              onPressed: () => teilen('${b.text}\n${zeitText(b.zeit)}'),
              icon: const Icon(Icons.share),
              label: const Text('Bericht teilen'),
              style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(48)),
            ),
            if (daten.binVerwalter && !wartet) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () async {
                  if (await nachfragen(context, 'Bericht löschen?', 'Der Bericht wird für alle gelöscht.', 'Löschen')) {
                    await daten.berichtLoeschen(b.id);
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                style: TextButton.styleFrom(foregroundColor: rot),
                child: const Text('Bericht löschen'),
              ),
            ],
          ],
        );
      }),
    );
  }
}

/// Alle Kontrollberichte – für den Verwalter von allen, sonst die eigenen
class BerichteSeite extends StatefulWidget {
  const BerichteSeite({super.key});

  @override
  State<BerichteSeite> createState() => _BerichteSeiteState();
}

class _BerichteSeiteState extends State<BerichteSeite> {
  String filter = 'Alle';
  bool nurOffen = false;

  /// Diese Berichte werden hervorgehoben. Beim Verlassen gelten alle als gesehen.
  final Set<String> _neueBeimOeffnen = {for (final b in daten.neueBerichte) b.id};

  @override
  void dispose() {
    daten.berichteAlsGesehen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kontrollberichte')),
      body: beobachte(() {
        final liste = daten.alleBerichte
            .where((b) => filter == 'Alle' || b.fahrzeug == filter)
            .where((b) => !nurOffen || b.offeneMaengel)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in ['Alle', ...fahrzeuge])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: f == filter,
                        selectedColor: rot,
                        labelStyle: TextStyle(color: f == filter ? Colors.white : null, fontWeight: FontWeight.w600),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => filter = f),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Abschnitt(
              kinder: [
                SwitchListTile(
                  title: const Text('Nur offene Mängel'),
                  value: nurOffen,
                  activeThumbColor: rot,
                  onChanged: (v) => setState(() => nurOffen = v),
                ),
              ],
            ),
            if (liste.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Keine Berichte',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              )
            else
              Abschnitt(
                kinder: [
                  for (final b in liste)
                    Container(
                      color: _neueBeimOeffnen.contains(b.id) ? const Color(0xFFFFF1E0) : null,
                      child: BerichtZeile(bericht: b, mitFahrzeug: true),
                    ),
                ],
              ),
          ],
        );
      }),
    );
  }
}

// MARK: Materialliste

class MaterialListe extends StatefulWidget {
  const MaterialListe({super.key});

  @override
  State<MaterialListe> createState() => _MaterialListeState();
}

class _MaterialListeState extends State<MaterialListe> with AutomaticKeepAliveClientMixin {
  String filter = 'Alle';
  String suche = '';

  @override
  bool get wantKeepAlive => true;

  void oeffne(Artikel? a) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ArtikelFormular(vorlage: a, fahrzeug: filter == 'Alle' ? fahrzeuge.first : filter),
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return beobachte(() {
      final alle = daten.material;
      final liste =
          alle
              .where((a) => filter == 'Alle' || a.fahrzeug == filter)
              .where((a) => suche.isEmpty || a.name.toLowerCase().contains(suche.toLowerCase()))
              .toList()
            ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      final abgelaufen = alle.where((a) => ablaufStatus(a.ablauf) == 2).length;
      final bald = alle.where((a) => ablaufStatus(a.ablauf) == 1).length;
      final unter = alle.where((a) => a.unterSoll).length;

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Abschnitt(
            kinder: [
              ListTile(
                title: const Text('Fahrzeug'),
                trailing: DropdownButton<String>(
                  value: filter,
                  underline: const SizedBox(),
                  items: [
                    for (final f in ['Alle', ...fahrzeuge]) DropdownMenuItem(value: f, child: Text(f)),
                  ],
                  onChanged: (f) => setState(() => filter = f!),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Suchen, z. B. Verbandpäckchen',
                    icon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => suche = v),
                ),
              ),
            ],
          ),
          if (abgelaufen + bald + unter > 0)
            Abschnitt(
              kinder: [
                if (abgelaufen > 0)
                  ListTile(
                    leading: const Icon(Icons.warning, color: rot),
                    title: Text('$abgelaufen abgelaufen', style: const TextStyle(color: rot)),
                  ),
                if (bald > 0)
                  ListTile(
                    leading: const Icon(Icons.schedule, color: orange),
                    title: Text('$bald laufen in 30 Tagen ab', style: const TextStyle(color: orange)),
                  ),
                if (unter > 0)
                  ListTile(
                    leading: const Icon(Icons.remove_circle, color: orange),
                    title: Text('$unter unter Sollbestand', style: const TextStyle(color: orange)),
                  ),
              ],
            ),
          Abschnitt(
            kinder: [
              if (liste.isEmpty)
                ListTile(
                  title: Text(
                    alle.isEmpty ? 'Noch kein Material eingetragen.' : 'Nichts gefunden.',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
              for (final a in liste) _ArtikelZeile(artikel: a, onTap: () => oeffne(a)),
            ],
          ),
          FilledButton.icon(
            onPressed: () => oeffne(null),
            icon: const Icon(Icons.add),
            label: const Text('Material eintragen'),
            style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(48)),
          ),
        ],
      );
    });
  }
}

class _ArtikelZeile extends StatelessWidget {
  final Artikel artikel;
  final VoidCallback onTap;
  const _ArtikelZeile({required this.artikel, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = ablaufStatus(artikel.ablauf);
    final ablauf = artikel.ablauf;
    return ListTile(
      onTap: onTap,
      title: Text(artikel.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(artikel.fahrzeug),
          if (ablauf != null)
            Text(
              status == 2 ? 'Abgelaufen am ${datumText(ablauf)}' : 'Ablauf ${datumText(ablauf)}',
              style: TextStyle(
                color: status == 2
                    ? rot
                    : status == 1
                    ? orange
                    : null,
              ),
            ),
        ],
      ),
      trailing: Text(
        artikel.soll > 0 ? '${artikel.ist} / ${artikel.soll}' : '${artikel.ist}',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: artikel.unterSoll ? orange : null),
      ),
    );
  }
}

class ArtikelFormular extends StatefulWidget {
  final Artikel? vorlage;
  final String fahrzeug;
  const ArtikelFormular({super.key, this.vorlage, required this.fahrzeug});

  @override
  State<ArtikelFormular> createState() => _ArtikelFormularState();
}

class _ArtikelFormularState extends State<ArtikelFormular> {
  late final name = TextEditingController(text: widget.vorlage?.name ?? '');
  late String fahrzeug = widget.vorlage?.fahrzeug ?? widget.fahrzeug;
  late int ist = widget.vorlage?.ist ?? 1;
  late int soll = widget.vorlage?.soll ?? 0;
  late DateTime? ablauf = widget.vorlage?.ablauf;

  Widget zaehler(String titel, int wert, void Function(int) setzen) => ListTile(
    title: Text('$titel: $wert'),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          icon: const Icon(Icons.remove),
          onPressed: wert > 0 ? () => setState(() => setzen(wert - 1)) : null,
        ),
        IconButton.filledTonal(
          icon: const Icon(Icons.add),
          onPressed: wert < 999 ? () => setState(() => setzen(wert + 1)) : null,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final v = widget.vorlage;
    return Scaffold(
      appBar: AppBar(title: Text(v == null ? 'Neues Material' : 'Material ändern')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Abschnitt(
            kinder: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: name,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: 'Bezeichnung, z. B. Verbandpäckchen groß'),
                ),
              ),
              ListTile(
                title: const Text('Fahrzeug'),
                trailing: DropdownButton<String>(
                  value: fahrzeug,
                  underline: const SizedBox(),
                  items: [for (final f in fahrzeuge) DropdownMenuItem(value: f, child: Text(f))],
                  onChanged: (f) => setState(() => fahrzeug = f!),
                ),
              ),
              zaehler('Vorhanden', ist, (x) => ist = x),
              zaehler('Sollbestand', soll, (x) => soll = x),
              ListTile(
                leading: const Icon(Icons.event),
                title: Text(ablauf == null ? 'Ablaufdatum (optional)' : 'Ablauf ${datumText(ablauf!)}'),
                trailing: ablauf == null
                    ? null
                    : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => ablauf = null)),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: ablauf ?? heute(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => ablauf = d);
                },
              ),
            ],
          ),
          FilledButton(
            onPressed: name.text.trim().isEmpty
                ? null
                : () {
                    daten.artikelSpeichern(
                      Artikel(
                        id: v?.id,
                        name: name.text.trim(),
                        fahrzeug: fahrzeug,
                        ist: ist,
                        soll: soll,
                        ablauf: ablauf,
                      ),
                    );
                    Navigator.pop(context);
                  },
            style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(48)),
            child: const Text('Speichern'),
          ),
          if (v != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () async {
                if (await nachfragen(context, 'Material löschen?', '„${v.name}“ wird gelöscht.', 'Löschen')) {
                  daten.artikelLoeschen(v.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
              style: OutlinedButton.styleFrom(foregroundColor: rot, minimumSize: const Size.fromHeight(48)),
              child: const Text('Material löschen'),
            ),
          ],
        ],
      ),
    );
  }
}
