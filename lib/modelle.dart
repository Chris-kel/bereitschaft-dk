import 'dart:math';

final _zufall = Random();

String neueId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36) +
    _zufall.nextInt(1 << 30).toRadixString(36);

const fahrzeuge = ['KTW 1', 'KTW 2', 'KTW 3', 'KTW 4', 'KdoW'];
const terminArten = ['Dienst', 'Ausbildung', 'Treffen'];
const funktionen = [
  'Sanitätshelfer',
  'Sanitäter',
  'Fahrer',
  'Einsatzleitung',
  'Helfer',
];

class Termin {
  final String id;
  String titel;
  DateTime datum;
  String uhrzeit;
  String ort;
  String art;

  Termin({
    String? id,
    required this.titel,
    required this.datum,
    this.uhrzeit = '',
    this.ort = '',
    this.art = 'Dienst',
  }) : id = id ?? neueId();

  Map<String, dynamic> toJson() => {
        'id': id,
        'titel': titel,
        'datum': datum.toIso8601String(),
        'uhrzeit': uhrzeit,
        'ort': ort,
        'art': art,
      };

  factory Termin.fromJson(Map<String, dynamic> j) => Termin(
        id: j['id'],
        titel: j['titel'] ?? '',
        datum: DateTime.parse(j['datum']),
        uhrzeit: j['uhrzeit'] ?? '',
        ort: j['ort'] ?? '',
        art: j['art'] ?? 'Dienst',
      );
}

class Einteilung {
  final String id;
  String name;
  String funktion;

  Einteilung({String? id, required this.name, required this.funktion})
      : id = id ?? neueId();

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'funktion': funktion};

  factory Einteilung.fromJson(Map<String, dynamic> j) =>
      Einteilung(id: j['id'], name: j['name'] ?? '', funktion: j['funktion'] ?? '');
}

/// Wer ist für welchen Termin eingeteilt, und wie viele Leute braucht es?
class Dienst {
  final String terminId;
  int bedarf;
  List<Einteilung> team;

  Dienst({required this.terminId, this.bedarf = 0, List<Einteilung>? team})
      : team = team ?? [];

  bool get fehlenLeute => team.length < bedarf;

  Map<String, dynamic> toJson() => {
        'terminId': terminId,
        'bedarf': bedarf,
        'team': team.map((e) => e.toJson()).toList(),
      };

  factory Dienst.fromJson(Map<String, dynamic> j) => Dienst(
        terminId: j['terminId'],
        bedarf: j['bedarf'] ?? 0,
        team: [for (final e in (j['team'] as List? ?? [])) Einteilung.fromJson(e)],
      );
}

class Pruefpunkt {
  final String gruppe;
  final String text;

  /// 0 = offen, 1 = in Ordnung, 2 = Mangel
  int status;
  String notiz;

  Pruefpunkt({required this.gruppe, required this.text, this.status = 0, this.notiz = ''});

  Map<String, dynamic> toJson() =>
      {'gruppe': gruppe, 'text': text, 'status': status, 'notiz': notiz};

  factory Pruefpunkt.fromJson(Map<String, dynamic> j) => Pruefpunkt(
        gruppe: j['gruppe'] ?? '',
        text: j['text'] ?? '',
        status: j['status'] ?? 0,
        notiz: j['notiz'] ?? '',
      );
}

class Bericht {
  final String id;
  final String fahrzeug;
  final DateTime zeit;
  final String pruefer;
  final String text;
  final int maengel;

  Bericht({
    String? id,
    required this.fahrzeug,
    required this.zeit,
    required this.pruefer,
    required this.text,
    required this.maengel,
  }) : id = id ?? neueId();

  Map<String, dynamic> toJson() => {
        'id': id,
        'fahrzeug': fahrzeug,
        'zeit': zeit.toIso8601String(),
        'pruefer': pruefer,
        'text': text,
        'maengel': maengel,
      };

  factory Bericht.fromJson(Map<String, dynamic> j) => Bericht(
        id: j['id'],
        fahrzeug: j['fahrzeug'] ?? '',
        zeit: DateTime.parse(j['zeit']),
        pruefer: j['pruefer'] ?? '',
        text: j['text'] ?? '',
        maengel: j['maengel'] ?? 0,
      );
}

class Artikel {
  final String id;
  String name;
  String fahrzeug;
  int ist;
  int soll;
  DateTime? ablauf;

  Artikel({
    String? id,
    required this.name,
    required this.fahrzeug,
    this.ist = 1,
    this.soll = 0,
    this.ablauf,
  }) : id = id ?? neueId();

  bool get unterSoll => soll > 0 && ist < soll;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fahrzeug': fahrzeug,
        'ist': ist,
        'soll': soll,
        'ablauf': ablauf?.toIso8601String(),
      };

  factory Artikel.fromJson(Map<String, dynamic> j) => Artikel(
        id: j['id'],
        name: j['name'] ?? '',
        fahrzeug: j['fahrzeug'] ?? fahrzeuge.first,
        ist: j['ist'] ?? 0,
        soll: j['soll'] ?? 0,
        ablauf: j['ablauf'] == null ? null : DateTime.parse(j['ablauf']),
      );
}

List<Pruefpunkt> checkliste(String fahrzeug) {
  final liste = <Pruefpunkt>[];
  void gruppe(String g, List<String> punkte) {
    for (final p in punkte) {
      liste.add(Pruefpunkt(gruppe: g, text: p));
    }
  }

  gruppe('Außen', [
    'Beleuchtung, Blinker und Bremslichter',
    'Blaulicht und Martinshorn',
    'Reifen: Profil, Luftdruck, keine Schäden',
    'Karosserie und Scheiben ohne neue Schäden',
  ]);
  gruppe('Motorraum', ['Motoröl', 'Kühlwasser', 'Bremsflüssigkeit']);
  gruppe('Fahrerraum', [
    'Tank mindestens 3/4 voll',
    'Funkgerät: Funkprobe durchgeführt',
    'Fahrzeugpapiere und Tankkarte vorhanden',
    'Feuerlöscher vorhanden, Prüfdatum gültig',
  ]);
  if (fahrzeug == 'KdoW') {
    gruppe('Ausstattung', [
      'Handfunkgeräte vollständig und geladen',
      'Einsatzunterlagen und Karten aktuell',
      'Führungsmittel: Westen, Lagekarte, Schreibzeug',
      'Verbandkasten vollständig, Ablaufdatum gültig',
    ]);
  } else {
    gruppe('Patientenraum', [
      'Trage und Tragestuhl in Ordnung',
      'Sauerstoff: Füllstand ausreichend, Reserveflasche voll',
      'Absaugpumpe: Funktion und Akku',
      'AED: Selbsttest bestanden',
      'Notfallrucksack vollständig und verplombt',
      'Patientenraum sauber und desinfiziert',
    ]);
  }
  gruppe('Abschluss', [
    'Ladekabel angeschlossen',
    'Fahrzeug abgeschlossen, Schlüssel am Platz',
  ]);
  return liste;
}
