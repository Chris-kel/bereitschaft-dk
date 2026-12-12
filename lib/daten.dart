import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'modelle.dart';

enum Verbindung { abgemeldet, laedt, nichtFreigeschaltet, bereit }

/// Alle Daten der App.
///
/// Gemeinsam auf dem Server: Termine, Dienstplan, Material, Mitglieder.
/// Kontrollberichte gehen an den Server: Verwalter sehen alle, Mitglieder ihre eigenen.
/// Nur auf dem Handy: laufende (noch nicht abgeschlossene) Fahrzeugkontrollen.
class AppDaten extends ChangeNotifier {
  SharedPreferences? _speicher;

  // Vom Server (eine Kopie liegt auch auf dem Handy, damit die App offline etwas zeigt)
  List<Termin> termine = [];
  List<Einteilung> einteilungen = [];
  List<Artikel> material = [];
  List<Mitglied> mitglieder = [];
  List<Bericht> berichte = [];

  // Nur auf dem Handy
  Map<String, List<Pruefpunkt>> kontrollen = {};

  /// Abgeschlossene Berichte, die noch nicht beim Server angekommen sind (z. B. ohne Internet)
  List<Bericht> ausstehend = [];

  /// Wann der Verwalter die Berichte zuletzt angesehen hat
  DateTime berichteGesehen = DateTime.fromMillisecondsSinceEpoch(0);

  // Aus der alten Version ohne Server (zum einmaligen Hochladen)
  List<Termin> alteTermine = [];
  Map<String, Map<String, dynamic>> alterDienstplan = {};
  List<Artikel> altesMaterial = [];

  Verbindung verbindung = Verbindung.abgemeldet;
  bool gibtMitglieder = true;
  final List<StreamSubscription<dynamic>> _abos = [];

  /// Meldungen für den Bildschirm, z. B. wenn das Internet fehlt
  final fehler = ValueNotifier<String?>(null);

  SupabaseClient get _db => Supabase.instance.client;

  String get meineEmail => (_db.auth.currentUser?.email ?? '').toLowerCase();

  Mitglied? get ich {
    for (final m in mitglieder) {
      if (m.email == meineEmail) return m;
    }
    return null;
  }

  String get meinName => ich?.name ?? '';
  bool get binVerwalter => ich?.verwalter ?? false;

  // MARK: Handy-Speicher

  Future<void> laden() async {
    final s = await SharedPreferences.getInstance();
    _speicher = s;
    List<dynamic> liste(String key) {
      try {
        return jsonDecode(s.getString(key) ?? '[]') as List<dynamic>;
      } catch (_) {
        return [];
      }
    }

    ausstehend = [for (final r in liste('berichte-ausstehend')) Bericht.fromRow(r)];
    // Berichte der alten Version werden einmalig an den Server geschickt
    final alteBerichte = liste('berichte');
    if (alteBerichte.isNotEmpty) {
      ausstehend.addAll([for (final j in alteBerichte) Bericht.fromJson(j)]);
      await s.remove('berichte');
      await s.setString('berichte-ausstehend', jsonEncode([for (final b in ausstehend) b.toRow()]));
    }
    berichteGesehen = DateTime.fromMillisecondsSinceEpoch(s.getInt('berichte-gesehen') ?? 0);
    for (final f in fahrzeuge) {
      final l = liste('kontrolle-$f');
      if (l.isNotEmpty) kontrollen[f] = [for (final j in l) Pruefpunkt.fromJson(j)];
    }

    termine = [for (final r in liste('cache-termine')) Termin.fromRow(r)];
    einteilungen = [for (final r in liste('cache-einteilungen')) Einteilung.fromRow(r)];
    material = [for (final r in liste('cache-material')) Artikel.fromRow(r)];
    mitglieder = [for (final r in liste('cache-mitglieder')) Mitglied.fromRow(r)];
    berichte = [for (final r in liste('cache-berichte')) Bericht.fromRow(r)];
    _sortieren();

    // Daten der alten Version (vor dem Server)
    if (!(s.getBool('alte-daten-erledigt') ?? false)) {
      alteTermine = [for (final j in liste('termine')) Termin.fromJson(j)];
      altesMaterial = [for (final j in liste('material')) Artikel.fromJson(j)];
      for (final j in liste('dienstplan')) {
        alterDienstplan[j['terminId']] = Map<String, dynamic>.from(j);
      }
    }
  }

  void _lokalSichern() {
    final s = _speicher;
    if (s == null) return;
    String json(List<dynamic> l) => jsonEncode([for (final e in l) e.toJson()]);
    String rows(List<dynamic> l) => jsonEncode([for (final e in l) e.toRow()]);
    s.setString('berichte-ausstehend', rows(ausstehend));
    s.setString('cache-berichte', rows(berichte));
    kontrollen.forEach((f, punkte) => s.setString('kontrolle-$f', json(punkte)));
    s.setString('cache-termine', rows(termine));
    s.setString('cache-einteilungen', rows(einteilungen));
    s.setString('cache-material', rows(material));
    s.setString('cache-mitglieder', rows(mitglieder));
  }

  /// Nach Änderungen an den laufenden Kontrollen aufrufen
  void speichern() {
    _lokalSichern();
    notifyListeners();
  }

  void _sortieren() {
    termine.sort((a, b) => a.datum.compareTo(b.datum));
    einteilungen.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    berichte.sort((a, b) => b.zeit.compareTo(a.zeit));
    mitglieder.sort(
      (a, b) => (a.name.isEmpty ? a.email : a.name).toLowerCase().compareTo(
        (b.name.isEmpty ? b.email : b.name).toLowerCase(),
      ),
    );
  }

  // MARK: Verbindung zum Server

  /// Startet nach der Anmeldung: lädt alles und hört auf Änderungen der anderen.
  Future<void> verbinden() async {
    _trennen();
    if (_db.auth.currentSession == null) {
      verbindung = Verbindung.abgemeldet;
      notifyListeners();
      return;
    }
    verbindung = Verbindung.laedt;
    notifyListeners();
    try {
      final rows = await _db.from('mitglieder').select();
      mitglieder = [for (final r in rows) Mitglied.fromRow(r)];
      if (ich == null) {
        gibtMitglieder = await _db.rpc('hat_mitglieder') as bool;
        verbindung = Verbindung.nichtFreigeschaltet;
        notifyListeners();
        return;
      }
    } catch (e) {
      // Kein Internet: mit den gespeicherten Daten weiterarbeiten
      if (ich == null) {
        verbindung = Verbindung.nichtFreigeschaltet;
        gibtMitglieder = true;
        fehler.value = 'Keine Verbindung zum Server. Bitte prüfe dein Internet.';
        notifyListeners();
        return;
      }
      fehler.value = 'Keine Verbindung zum Server – du siehst den letzten gespeicherten Stand.';
    }
    verbindung = Verbindung.bereit;
    notifyListeners();

    void abo<T>(String tabelle, T Function(Map<String, dynamic>) machen, void Function(List<T>) setzen) {
      _abos.add(
        _db.from(tabelle).stream(primaryKey: [tabelle == 'mitglieder' ? 'email' : 'id']).listen((rows) {
          setzen([for (final r in rows) machen(r)]);
          _sortieren();
          _lokalSichern();
          notifyListeners();
        }, onError: (_) {}),
      );
    }

    abo('termine', Termin.fromRow, (l) => termine = l);
    abo('einteilungen', Einteilung.fromRow, (l) => einteilungen = l);
    abo('material', Artikel.fromRow, (l) => material = l);
    abo('mitglieder', Mitglied.fromRow, (l) {
      mitglieder = l;
      if (ich == null && l.isNotEmpty) {
        // Man wurde gerade ausgetragen
        verbindung = Verbindung.nichtFreigeschaltet;
      }
    });
    _abos.add(
      _db.from('berichte').stream(primaryKey: ['id']).order('zeit', ascending: false).limit(300).listen((rows) {
        berichte = [for (final r in rows) Bericht.fromRow(r)];
        ausstehend.removeWhere((a) => berichte.any((b) => b.id == a.id));
        _sortieren();
        _lokalSichern();
        notifyListeners();
      }, onError: (_) {}),
    );
    unawaited(ausstehendeSenden());
  }

  void _trennen() {
    for (final a in _abos) {
      a.cancel();
    }
    _abos.clear();
  }

  Future<void> abmelden() async {
    _trennen();
    await _db.auth.signOut();
    termine = [];
    einteilungen = [];
    material = [];
    mitglieder = [];
    berichte = [];
    _lokalSichern();
    verbindung = Verbindung.abgemeldet;
    notifyListeners();
  }

  /// Führt eine Änderung auf dem Server aus und meldet Fehler verständlich.
  Future<bool> _server(Future<dynamic> Function() aktion) async {
    try {
      await aktion();
      return true;
    } on PostgrestException catch (e) {
      fehler.value = e.code == '42501'
          ? 'Dafür fehlt dir die Berechtigung.'
          : 'Der Server hat die Änderung abgelehnt: ${e.message}';
    } catch (_) {
      fehler.value = 'Keine Verbindung zum Server. Die Änderung wurde nicht gespeichert.';
    }
    return false;
  }

  /// Ändert die Liste sofort auf dem Handy, damit die App flott reagiert.
  /// Der Server schickt danach den richtigen Stand.
  void _sofort(void Function() aenderung) {
    aenderung();
    _sortieren();
    notifyListeners();
  }

  // MARK: Termine

  Termin? termin(String id) {
    for (final t in termine) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<bool> terminSpeichern(Termin t) {
    _sofort(() {
      termine.removeWhere((x) => x.id == t.id);
      termine.add(t);
    });
    return _server(() => _db.from('termine').upsert(t.toRow()));
  }

  Future<bool> terminLoeschen(String id) {
    _sofort(() {
      termine.removeWhere((t) => t.id == id);
      einteilungen.removeWhere((e) => e.terminId == id);
    });
    return _server(() => _db.from('termine').delete().eq('id', id));
  }

  // MARK: Dienstplan

  Dienst? dienst(String terminId) {
    final t = termin(terminId);
    if (t == null) return null;
    return Dienst(
      terminId: terminId,
      bedarf: t.bedarf,
      team: [
        for (final e in einteilungen)
          if (e.terminId == terminId) e,
      ],
    );
  }

  Future<bool> setzeBedarf(String terminId, int bedarf) {
    final t = termin(terminId);
    if (t == null) return Future.value(false);
    _sofort(() => t.bedarf = bedarf);
    return _server(() => _db.from('termine').update({'bedarf': bedarf}).eq('id', terminId));
  }

  Future<bool> eintragen(String terminId, String name, String funktion) {
    final e = Einteilung(terminId: terminId, name: name, funktion: funktion);
    _sofort(() => einteilungen.add(e));
    return _server(() => _db.from('einteilungen').insert(e.toRow()));
  }

  Future<bool> austragen(String id) {
    _sofort(() => einteilungen.removeWhere((e) => e.id == id));
    return _server(() => _db.from('einteilungen').delete().eq('id', id));
  }

  // MARK: Material

  Future<bool> artikelSpeichern(Artikel a) {
    _sofort(() {
      material.removeWhere((x) => x.id == a.id);
      material.add(a);
    });
    return _server(() => _db.from('material').upsert(a.toRow()));
  }

  Future<bool> artikelLoeschen(String id) {
    _sofort(() => material.removeWhere((a) => a.id == id));
    return _server(() => _db.from('material').delete().eq('id', id));
  }

  // MARK: Mitglieder

  Future<bool> alsErsterBeitreten(String name) async {
    final ok = await _server(() => _db.rpc('als_erster_beitreten', params: {'anzeigename': name}));
    if (ok) await verbinden();
    return ok && verbindung == Verbindung.bereit;
  }

  Future<bool> meinNameSetzen(String name) async {
    final i = ich;
    if (i != null) {
      _sofort(() {
        mitglieder.remove(i);
        mitglieder.add(Mitglied(email: i.email, name: name, verwalter: i.verwalter));
      });
    }
    return _server(() => _db.rpc('mein_name_setzen', params: {'neuer_name': name}));
  }

  Future<bool> mitgliedSpeichern(Mitglied m) {
    _sofort(() {
      mitglieder.removeWhere((x) => x.email == m.email);
      mitglieder.add(m);
    });
    return _server(() => _db.from('mitglieder').upsert(m.toRow()));
  }

  Future<bool> mitgliedEntfernen(String email) {
    _sofort(() => mitglieder.removeWhere((m) => m.email == email));
    return _server(() => _db.from('mitglieder').delete().eq('email', email));
  }

  // MARK: Fahrzeugkontrolle (nur auf dem Handy)

  List<Pruefpunkt> kontrolle(String fahrzeug) => kontrollen.putIfAbsent(fahrzeug, () => checkliste(fahrzeug));

  void kontrolleNeu(String fahrzeug) {
    kontrollen[fahrzeug] = checkliste(fahrzeug);
    speichern();
  }

  // MARK: Kontrollberichte

  /// Alle Berichte, die dieses Handy kennt: noch nicht gesendete zuerst, dann die vom Server
  List<Bericht> get alleBerichte => [...ausstehend.reversed, ...berichte];

  bool istAusstehend(Bericht b) => ausstehend.any((a) => a.id == b.id);

  /// Neue Berichte anderer seit dem letzten Ansehen (für den Verwalter)
  List<Bericht> get neueBerichte => [
    for (final b in berichte)
      if (b.zeit.isAfter(berichteGesehen) && b.email != meineEmail) b,
  ];

  List<Bericht> get offeneMaengel => [
    for (final b in berichte)
      if (b.offeneMaengel) b,
  ];

  void berichteAlsGesehen() {
    if (neueBerichte.isEmpty) return;
    berichteGesehen = DateTime.now();
    _speicher?.setInt('berichte-gesehen', berichteGesehen.millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Schließt eine Kontrolle ab und schickt den Bericht an die Bereitschaftsleitung.
  /// Ohne Internet wartet er auf dem Handy und wird später automatisch gesendet.
  Future<bool> berichtAbgeben(Bericht b) async {
    ausstehend.add(b);
    _lokalSichern();
    notifyListeners();
    await ausstehendeSenden();
    return !istAusstehend(b);
  }

  bool _sendetGerade = false;

  Future<void> ausstehendeSenden() async {
    if (_sendetGerade || ausstehend.isEmpty || verbindung != Verbindung.bereit) return;
    _sendetGerade = true;
    try {
      for (final b in [...ausstehend]) {
        final row = b.toRow()..['pruefer_email'] = meineEmail;
        if ((row['pruefer'] as String).isEmpty) row['pruefer'] = meinName;
        await _db.from('berichte').upsert(row, ignoreDuplicates: true);
        ausstehend.removeWhere((a) => a.id == b.id);
        if (!berichte.any((x) => x.id == b.id)) berichte.add(Bericht.fromRow(row));
        _sortieren();
        _lokalSichern();
        notifyListeners();
      }
    } catch (_) {
      // Kein Internet: beim nächsten Verbinden nochmal
    } finally {
      _sendetGerade = false;
    }
  }

  Future<bool> berichtErledigt(Bericht b, bool erledigt) {
    _sofort(() => b.erledigt = erledigt);
    return _server(() => _db.from('berichte').update({'erledigt': erledigt}).eq('id', b.id));
  }

  Future<bool> berichtLoeschen(String id) {
    _sofort(() => berichte.removeWhere((b) => b.id == id));
    return _server(() => _db.from('berichte').delete().eq('id', id));
  }

  // MARK: Push-Benachrichtigungen (ntfy, nur für Verwalter)

  /// Liest das geheime ntfy-Thema vom Server; null = noch nicht eingerichtet
  Future<String?> pushThema() async {
    try {
      return await _db.rpc('push_thema') as String?;
    } catch (_) {
      fehler.value = 'Keine Verbindung zum Server.';
      return null;
    }
  }

  Future<bool> pushThemaSetzen(String? thema) =>
      _server(() => _db.rpc('push_thema_setzen', params: {'thema': thema ?? ''}));

  Future<bool> pushTest() async {
    var ok = false;
    final erreicht = await _server(() async => ok = await _db.rpc('push_test') as bool);
    return erreicht && ok;
  }

  // MARK: Push bei neuen Terminen (ntfy, für alle Mitglieder)

  /// Das Termin-Thema; der Server erzeugt es beim ersten Abruf
  Future<String?> termineThema() async {
    try {
      return await _db.rpc('termine_thema') as String?;
    } catch (_) {
      fehler.value = 'Keine Verbindung zum Server.';
      return null;
    }
  }

  Future<String?> termineThemaErneuern() async {
    String? t;
    await _server(() async => t = await _db.rpc('termine_thema_erneuern') as String?);
    return t;
  }

  Future<bool> termineTest() async {
    var ok = false;
    final erreicht = await _server(() async => ok = await _db.rpc('termine_push_test') as bool);
    return erreicht && ok;
  }

  // MARK: Alte Daten hochladen

  bool get hatAlteDaten => alteTermine.isNotEmpty || altesMaterial.isNotEmpty;

  Future<bool> alteDatenHochladen() async {
    final neueTermine = <Map<String, dynamic>>[];
    final neueEinteilungen = <Map<String, dynamic>>[];
    for (final alt in alteTermine) {
      final d = alterDienstplan[alt.id];
      final t = Termin(
        titel: alt.titel,
        datum: alt.datum,
        uhrzeit: alt.uhrzeit,
        ort: alt.ort,
        art: alt.art,
        bedarf: d?['bedarf'] ?? 0,
      );
      neueTermine.add(t.toRow());
      for (final e in (d?['team'] as List? ?? [])) {
        neueEinteilungen.add(Einteilung.fromJson(Map<String, dynamic>.from(e), t.id).toRow());
      }
    }
    final neuesMaterial = [
      for (final a in altesMaterial)
        Artikel(name: a.name, fahrzeug: a.fahrzeug, ist: a.ist, soll: a.soll, ablauf: a.ablauf).toRow(),
    ];
    final ok = await _server(() async {
      if (neueTermine.isNotEmpty) await _db.from('termine').insert(neueTermine);
      if (neueEinteilungen.isNotEmpty) await _db.from('einteilungen').insert(neueEinteilungen);
      if (neuesMaterial.isNotEmpty) await _db.from('material').insert(neuesMaterial);
    });
    if (ok) await alteDatenVerwerfen();
    return ok;
  }

  Future<void> alteDatenVerwerfen() async {
    alteTermine = [];
    altesMaterial = [];
    alterDienstplan = {};
    await _speicher?.setBool('alte-daten-erledigt', true);
    notifyListeners();
  }
}

final daten = AppDaten();
