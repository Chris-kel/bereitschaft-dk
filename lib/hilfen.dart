import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'daten.dart';
import 'modelle.dart';

const rot = Color(0xFFE60005);
const orange = Color(0xFFE67700);
const gruen = Color(0xFF1E8E3E);

const _monate = ['Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun', 'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez'];

String zwei(int n) => n.toString().padLeft(2, '0');

String datumText(DateTime d) => '${zwei(d.day)}.${zwei(d.month)}.${d.year}';

String zeitText(DateTime d) => '${datumText(d)}, ${zwei(d.hour)}:${zwei(d.minute)} Uhr';

String monatKurz(DateTime d) => _monate[d.month - 1];

DateTime heute() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

bool istVorbei(Termin t) => t.datum.isBefore(heute());

/// 0 = in Ordnung, 1 = läuft in 30 Tagen ab, 2 = abgelaufen
int ablaufStatus(DateTime? ablauf) {
  if (ablauf == null) return 0;
  if (ablauf.isBefore(heute())) return 2;
  if (!ablauf.isAfter(heute().add(const Duration(days: 30)))) return 1;
  return 0;
}

String mehrzahl(int n, String eins, String viele) => n == 1 ? '1 $eins' : '$n $viele';

/// Baut das Widget neu, sobald sich die Daten ändern.
Widget beobachte(Widget Function() bauen) =>
    ListenableBuilder(listenable: daten, builder: (context, _) => bauen());

Future<void> teilen(String text) => SharePlus.instance.share(ShareParams(text: text));

Future<void> oeffnen(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

Future<bool> nachfragen(BuildContext context, String titel, String text, String knopf) async {
  final ja = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titel),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: TextButton.styleFrom(foregroundColor: rot),
          child: Text(knopf),
        ),
      ],
    ),
  );
  return ja ?? false;
}

/// Überschrift über einem Abschnitt
class Ueberschrift extends StatelessWidget {
  final String text;
  const Ueberschrift(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      );
}

/// Kleine graue Überschrift über einer Karte (wie in den iPhone-Einstellungen)
class Abschnitt extends StatelessWidget {
  final String? titel;
  final List<Widget> kinder;
  final String? fusszeile;
  const Abschnitt({super.key, this.titel, required this.kinder, this.fusszeile});

  @override
  Widget build(BuildContext context) {
    final grau = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (titel != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Text(titel!.toUpperCase(), style: TextStyle(fontSize: 13, color: grau, letterSpacing: 0.3)),
            ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < kinder.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 16),
                  kinder[i],
                ],
              ],
            ),
          ),
          if (fusszeile != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Text(fusszeile!, style: TextStyle(fontSize: 13, color: grau)),
            ),
        ],
      ),
    );
  }
}

/// Ein Termin mit Kalenderblatt, wie in der Liste und auf der Startseite
class TerminKarte extends StatelessWidget {
  final Termin termin;
  final Dienst? dienst;
  const TerminKarte({super.key, required this.termin, this.dienst});

  @override
  Widget build(BuildContext context) {
    final grau = Theme.of(context).colorScheme.onSurfaceVariant;
    final d = dienst;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                color: rot,
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(monatKurz(termin.datum),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('${termin.datum.day}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(termin.art, style: const TextStyle(color: rot, fontSize: 12, fontWeight: FontWeight.bold)),
              Text(termin.titel, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              Text(
                termin.uhrzeit.isEmpty ? datumText(termin.datum) : '${datumText(termin.datum)}, ${termin.uhrzeit} Uhr',
                style: TextStyle(color: grau),
              ),
              if (termin.ort.isNotEmpty) Text(termin.ort, style: TextStyle(color: grau)),
              if (d != null && (d.bedarf > 0 || d.team.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Icon(Icons.groups, size: 18, color: d.fehlenLeute ? orange : gruen),
                      const SizedBox(width: 6),
                      Text(
                        d.bedarf > 0 ? '${d.team.length} von ${d.bedarf} eingeteilt' : '${d.team.length} eingeteilt',
                        style: TextStyle(fontWeight: FontWeight.bold, color: d.fehlenLeute ? orange : gruen),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
