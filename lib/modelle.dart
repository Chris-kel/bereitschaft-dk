import 'dart:math';

final _zufall = Random.secure();

/// Zufällige UUID (Version 4), wie die Datenbank sie erwartet
String neueUuid() {
  final b = List<int>.generate(16, (_) => _zufall.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

String datumSql(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const fahrzeuge = ['KTW 1', 'KTW 2', 'KTW 3', 'KTW 4', 'KdoW'];
const terminArten = ['Dienst', 'Ausbildung', 'Treffen'];
const funktionen = ['Sanitätshelfer', 'Sanitäter', 'Fahrer', 'Einsatzleitung', 'Helfer'];

class Termin {
  final String id;
  String titel;
  DateTime datum;
  String uhrzeit;
  String ort;
  String art;
  int bedarf;

  Termin({
    String? id,
    required this.titel,
    required this.datum,
    this.uhrzeit = '',
    this.ort = '',
    this.art = 'Dienst',
    this.bedarf = 0,
  }) : id = id ?? neueUuid();

  /// So steht der Termin in der Datenbank
  Map<String, dynamic> toRow() => {
    'id': id,
    'titel': titel,
    'datum': datumSql(datum),
    'uhrzeit': uhrzeit,
    'ort': ort,
    'art': art,
    'bedarf': bedarf,
  };

  factory Termin.fromRow(Map<String, dynamic> r) => Termin(
    id: r['id'],
    titel: r['titel'] ?? '',
    datum: DateTime.parse(r['datum']),
    uhrzeit: r['uhrzeit'] ?? '',
    ort: r['ort'] ?? '',
    art: r['art'] ?? 'Dienst',
    bedarf: r['bedarf'] ?? 0,
  );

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
  final String terminId;
  String name;
  String funktion;

  Einteilung({String? id, required this.terminId, required this.name, required this.funktion}) : id = id ?? neueUuid();

  Map<String, dynamic> toRow() => {'id': id, 'termin_id': terminId, 'name': name, 'funktion': funktion};

  factory Einteilung.fromRow(Map<String, dynamic> r) =>
      Einteilung(id: r['id'], terminId: r['termin_id'], name: r['name'] ?? '', funktion: r['funktion'] ?? '');

  // Format der alten, nur lokal gespeicherten Version
  factory Einteilung.fromJson(Map<String, dynamic> j, String terminId) =>
      Einteilung(terminId: terminId, name: j['name'] ?? '', funktion: j['funktion'] ?? '');
}

/// Wer ist für einen Termin eingeteilt, und wie viele Leute braucht es?
class Dienst {
  final String terminId;
  final int bedarf;
  final List<Einteilung> team;

  Dienst({required this.terminId, this.bedarf = 0, List<Einteilung>? team}) : team = team ?? [];

  bool get fehlenLeute => team.length < bedarf;
}

class Mitglied {
  final String email;
  final String name;
  final bool verwalter;

  Mitglied({required this.email, this.name = '', this.verwalter = false});

  Map<String, dynamic> toRow() => {'email': email, 'name': name, 'verwalter': verwalter};

  factory Mitglied.fromRow(Map<String, dynamic> r) =>
      Mitglied(email: r['email'] ?? '', name: r['name'] ?? '', verwalter: r['verwalter'] ?? false);
}

class Pruefpunkt {
  final String gruppe;
  final String text;

  /// 0 = offen, 1 = in Ordnung, 2 = Mangel
  int status;
  String notiz;

  Pruefpunkt({required this.gruppe, required this.text, this.status = 0, this.notiz = ''});

  Map<String, dynamic> toJson() => {'gruppe': gruppe, 'text': text, 'status': status, 'notiz': notiz};

  factory Pruefpunkt.fromJson(Map<String, dynamic> j) =>
      Pruefpunkt(gruppe: j['gruppe'] ?? '', text: j['text'] ?? '', status: j['status'] ?? 0, notiz: j['notiz'] ?? '');
}

class Bericht {
  final String id;
  final String fahrzeug;
  final DateTime zeit;
  final String pruefer;
  final String email;
  final String text;
  final int maengel;
  bool erledigt;

  Bericht({
    String? id,
    required this.fahrzeug,
    required this.zeit,
    required this.pruefer,
    this.email = '',
    required this.text,
    required this.maengel,
    this.erledigt = false,
  }) : id = id ?? neueUuid();

  /// Gibt es Mängel, um die sich noch niemand gekümmert hat?
  bool get offeneMaengel => maengel > 0 && !erledigt;

  Map<String, dynamic> toRow() => {
    'id': id,
    'fahrzeug': fahrzeug,
    'zeit': zeit.toUtc().toIso8601String(),
    'pruefer': pruefer,
    'pruefer_email': email,
    'text': text,
    'maengel': maengel,
    'erledigt': erledigt,
  };

  factory Bericht.fromRow(Map<String, dynamic> r) => Bericht(
    id: r['id'],
    fahrzeug: r['fahrzeug'] ?? '',
    zeit: DateTime.parse(r['zeit']).toLocal(),
    pruefer: r['pruefer'] ?? '',
    email: r['pruefer_email'] ?? '',
    text: r['text'] ?? '',
    maengel: r['maengel'] ?? 0,
    erledigt: r['erledigt'] ?? false,
  );

  /// Berichte aus der alten Version (nur auf dem Handy gespeichert)
  factory Bericht.fromJson(Map<String, dynamic> j) => Bericht(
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

  Artikel({String? id, required this.name, required this.fahrzeug, this.ist = 1, this.soll = 0, this.ablauf})
    : id = id ?? neueUuid();

  bool get unterSoll => soll > 0 && ist < soll;

  Map<String, dynamic> toRow() => {
    'id': id,
    'name': name,
    'fahrzeug': fahrzeug,
    'ist': ist,
    'soll': soll,
    'ablauf': ablauf == null ? null : datumSql(ablauf!),
  };

  factory Artikel.fromRow(Map<String, dynamic> r) => Artikel(
    id: r['id'],
    name: r['name'] ?? '',
    fahrzeug: r['fahrzeug'] ?? fahrzeuge.first,
    ist: r['ist'] ?? 0,
    soll: r['soll'] ?? 0,
    ablauf: r['ablauf'] == null ? null : DateTime.parse(r['ablauf']),
  );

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
  gruppe('Abschluss', ['Ladekabel angeschlossen', 'Fahrzeug abgeschlossen, Schlüssel am Platz']);
  return liste;
}
