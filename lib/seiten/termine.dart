import 'package:material_ui/material_ui.dart';

import '../daten.dart';
import '../hilfen.dart';
import '../modelle.dart';

class TermineSeite extends StatefulWidget {
  const TermineSeite({super.key});

  @override
  State<TermineSeite> createState() => _TermineSeiteState();
}

class _TermineSeiteState extends State<TermineSeite> {
  String filter = 'Alle';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Termine', style: TextStyle(fontWeight: FontWeight.bold))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TerminFormular(standardArt: filter == 'Alle' ? 'Dienst' : filter)),
        ),
        backgroundColor: rot,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Termin eintragen'),
      ),
      body: beobachte(() {
        final liste = daten.termine.where((t) => filter == 'Alle' || t.art == filter).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: [
                  for (final a in ['Alle', ...terminArten]) ButtonSegment(value: a, label: Text(a)),
                ],
                selected: {filter},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => filter = s.first),
              ),
            ),
            const SizedBox(height: 16),
            Abschnitt(
              fusszeile: 'Tippe auf einen Termin für den Dienstplan, zum Ändern oder Löschen. Vergangene Termine sind blass.',
              kinder: [
                if (liste.isEmpty)
                  ListTile(
                    title: Text(
                      daten.termine.isEmpty ? 'Noch keine Termine eingetragen.' : 'Keine Termine in dieser Kategorie.',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ),
                for (final t in liste)
                  InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TerminDetail(terminId: t.id))),
                    child: Opacity(
                      opacity: istVorbei(t) ? 0.45 : 1,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(child: TerminKarte(termin: t, dienst: daten.dienst(t.id))),
                            const Icon(Icons.chevron_right, color: Colors.black26),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      }),
    );
  }
}

/// Formular zum Eintragen und Ändern eines Termins
class TerminFormular extends StatefulWidget {
  final Termin? vorlage;
  final String standardArt;
  const TerminFormular({super.key, this.vorlage, this.standardArt = 'Dienst'});

  @override
  State<TerminFormular> createState() => _TerminFormularState();
}

class _TerminFormularState extends State<TerminFormular> {
  late final titel = TextEditingController(text: widget.vorlage?.titel ?? '');
  late final ort = TextEditingController(text: widget.vorlage?.ort ?? '');
  late DateTime? datum = widget.vorlage?.datum;
  late String uhrzeit = widget.vorlage?.uhrzeit ?? '';
  late String art = widget.vorlage?.art ?? widget.standardArt;

  bool get fertig => titel.text.trim().isNotEmpty && datum != null;

  Future<void> datumWaehlen() async {
    final d = await showDatePicker(
      context: context,
      initialDate: datum ?? heute(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => datum = d);
  }

  Future<void> uhrzeitWaehlen() async {
    final teile = uhrzeit.split(':');
    final start = teile.length == 2
        ? TimeOfDay(hour: int.tryParse(teile[0]) ?? 18, minute: int.tryParse(teile[1]) ?? 0)
        : const TimeOfDay(hour: 18, minute: 0);
    final z = await showTimePicker(context: context, initialTime: start);
    if (z != null) setState(() => uhrzeit = '${zwei(z.hour)}:${zwei(z.minute)}');
  }

  void speichern() {
    daten.terminSpeichern(Termin(
      id: widget.vorlage?.id,
      titel: titel.text.trim(),
      datum: datum!,
      uhrzeit: uhrzeit,
      ort: ort.text.trim(),
      art: art,
    ));
    Navigator.pop(context);
  }

  Future<void> loeschen() async {
    final v = widget.vorlage!;
    if (await nachfragen(context, 'Termin löschen?', '„${v.titel}“ und der Dienstplan dazu werden gelöscht.', 'Löschen')) {
      daten.terminLoeschen(v.id);
      if (mounted) Navigator.pop(context, 'geloescht');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.vorlage == null ? 'Neuer Termin' : 'Termin ändern')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Abschnitt(kinder: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: titel,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Was? z. B. Sanitätsdienst Stadtfest'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: Text(datum == null ? 'Datum wählen' : datumText(datum!)),
              textColor: datum == null ? rot : null,
              onTap: datumWaehlen,
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(uhrzeit.isEmpty ? 'Uhrzeit (optional)' : '$uhrzeit Uhr'),
              trailing: uhrzeit.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => uhrzeit = '')),
              onTap: uhrzeitWaehlen,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(controller: ort, decoration: const InputDecoration(hintText: 'Wo?')),
            ),
            ListTile(
              title: const Text('Art'),
              trailing: DropdownButton<String>(
                value: art,
                underline: const SizedBox(),
                items: [for (final a in terminArten) DropdownMenuItem(value: a, child: Text(a))],
                onChanged: (a) => setState(() => art = a!),
              ),
            ),
          ]),
          FilledButton(
            onPressed: fertig ? speichern : null,
            style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(48)),
            child: const Text('Speichern'),
          ),
          if (widget.vorlage != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: loeschen,
              style: OutlinedButton.styleFrom(foregroundColor: rot, minimumSize: const Size.fromHeight(48)),
              child: const Text('Termin löschen'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dienstplan eines Termins
class TerminDetail extends StatefulWidget {
  final String terminId;
  const TerminDetail({super.key, required this.terminId});

  @override
  State<TerminDetail> createState() => _TerminDetailState();
}

class _TerminDetailState extends State<TerminDetail> {
  final name = TextEditingController();
  String funktion = funktionen.first;

  void eintragen(String n) {
    if (n.trim().isEmpty) return;
    daten.dienstAnlegen(widget.terminId).team.add(Einteilung(name: n.trim(), funktion: funktion));
    daten.speichern();
  }

  String planText(Termin t, Dienst? d) {
    final zeilen = ['Dienstplan: ${t.titel}'];
    var wann = datumText(t.datum);
    if (t.uhrzeit.isNotEmpty) wann += ', ${t.uhrzeit} Uhr';
    if (t.ort.isNotEmpty) wann += ', ${t.ort}';
    zeilen.add(wann);
    for (final e in d?.team ?? <Einteilung>[]) {
      zeilen.add('• ${e.name} (${e.funktion})');
    }
    if (d != null && d.fehlenLeute) {
      zeilen.add('Es fehlen noch ${d.bedarf - d.team.length} Leute. Wer kann?');
    }
    return zeilen.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return beobachte(() {
      final t = daten.termin(widget.terminId);
      if (t == null) {
        return Scaffold(appBar: AppBar(), body: const Center(child: Text('Dieser Termin wurde gelöscht.')));
      }
      final d = daten.dienst(t.id);
      final team = d?.team ?? <Einteilung>[];
      final bedarf = d?.bedarf ?? 0;
      final binDabei = team.any((e) => e.name == daten.meinName);
      return Scaffold(
        appBar: AppBar(
          title: Text(t.titel, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Dienstplan teilen',
              icon: const Icon(Icons.share),
              onPressed: () => teilen(planText(t, d)),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Abschnitt(kinder: [
              Padding(padding: const EdgeInsets.all(14), child: TerminKarte(termin: t)),
              ListTile(
                leading: const Icon(Icons.edit, color: rot),
                title: const Text('Termin ändern oder löschen', style: TextStyle(color: rot)),
                onTap: () async {
                  final r = await Navigator.push(context, MaterialPageRoute(builder: (_) => TerminFormular(vorlage: t)));
                  if (r == 'geloescht' && context.mounted) Navigator.pop(context);
                },
              ),
            ]),
            Abschnitt(kinder: [
              ListTile(
                title: Text('Benötigt: ${mehrzahl(bedarf, 'Person', 'Personen')}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      icon: const Icon(Icons.remove),
                      onPressed: bedarf == 0
                          ? null
                          : () {
                              daten.dienstAnlegen(t.id).bedarf = bedarf - 1;
                              daten.speichern();
                            },
                    ),
                    IconButton.filledTonal(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        daten.dienstAnlegen(t.id).bedarf = bedarf + 1;
                        daten.speichern();
                      },
                    ),
                  ],
                ),
              ),
              if (bedarf > team.length)
                ListTile(
                  leading: const Icon(Icons.error, color: orange),
                  title: Text('Es fehlen noch ${bedarf - team.length}', style: const TextStyle(color: orange)),
                )
              else if (bedarf > 0)
                const ListTile(
                  leading: Icon(Icons.check_circle, color: gruen),
                  title: Text('Alle Plätze besetzt', style: TextStyle(color: gruen)),
                ),
            ]),
            Abschnitt(
              titel: 'Eingeteilt (${team.length})',
              kinder: [
                if (team.isEmpty)
                  const ListTile(title: Text('Noch niemand eingeteilt.', style: TextStyle(color: Colors.black54))),
                for (final e in team)
                  ListTile(
                    title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(e.funktion),
                    trailing: IconButton(
                      tooltip: 'Austragen',
                      icon: const Icon(Icons.cancel, color: Colors.black38),
                      onPressed: () {
                        d!.team.removeWhere((x) => x.id == e.id);
                        daten.speichern();
                      },
                    ),
                  ),
              ],
            ),
            Abschnitt(
              titel: 'Person einteilen',
              fusszeile: daten.meinName.isEmpty
                  ? 'Tipp: Trag unter „Fahrzeuge“ deinen Namen ein, dann kannst du dich hier mit einem Tipp eintragen.'
                  : null,
              kinder: [
                if (daten.meinName.isNotEmpty && !binDabei)
                  ListTile(
                    leading: const Icon(Icons.front_hand, color: rot),
                    title: Text('Mich eintragen (${daten.meinName})', style: const TextStyle(color: rot)),
                    onTap: () => eintragen(daten.meinName),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: name,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'Name'),
                  ),
                ),
                ListTile(
                  title: const Text('Funktion'),
                  trailing: DropdownButton<String>(
                    value: funktion,
                    underline: const SizedBox(),
                    items: [for (final f in funktionen) DropdownMenuItem(value: f, child: Text(f))],
                    onChanged: (f) => setState(() => funktion = f!),
                  ),
                ),
                ListTile(
                  enabled: name.text.trim().isNotEmpty,
                  title: Text('Einteilen', style: TextStyle(color: name.text.trim().isEmpty ? Colors.black38 : rot)),
                  onTap: () {
                    eintragen(name.text);
                    name.clear();
                    setState(() {});
                  },
                ),
              ],
            ),
            OutlinedButton.icon(
              onPressed: () => teilen(planText(t, d)),
              icon: const Icon(Icons.share),
              label: const Text('Dienstplan teilen'),
              style: OutlinedButton.styleFrom(foregroundColor: rot, minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      );
    });
  }
}
