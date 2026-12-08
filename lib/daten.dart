import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modelle.dart';

/// Alle Daten der App. Sie werden auf dem Gerät gespeichert
/// (Android: SharedPreferences, iPhone: UserDefaults, Browser: localStorage).
class AppDaten extends ChangeNotifier {
  SharedPreferences? _speicher;

  List<Termin> termine = [];
  List<Dienst> dienstplan = [];
  Map<String, List<Pruefpunkt>> kontrollen = {};
  List<Bericht> berichte = [];
  List<Artikel> material = [];
  String meinName = '';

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

    termine = [for (final j in liste('termine')) Termin.fromJson(j)];
    dienstplan = [for (final j in liste('dienstplan')) Dienst.fromJson(j)];
    berichte = [for (final j in liste('berichte')) Bericht.fromJson(j)];
    material = [for (final j in liste('material')) Artikel.fromJson(j)];
    for (final f in fahrzeuge) {
      final l = liste('kontrolle-$f');
      if (l.isNotEmpty) {
        kontrollen[f] = [for (final j in l) Pruefpunkt.fromJson(j)];
      }
    }
    meinName = s.getString('meinName') ?? '';
    _sortieren();
  }

  /// Nach jeder Änderung aufrufen: speichert alles und zeichnet die App neu.
  void speichern() {
    final s = _speicher;
    if (s != null) {
      String json(List<dynamic> l) => jsonEncode([for (final e in l) e.toJson()]);
      s.setString('termine', json(termine));
      s.setString('dienstplan', json(dienstplan));
      s.setString('berichte', json(berichte));
      s.setString('material', json(material));
      kontrollen.forEach((f, punkte) => s.setString('kontrolle-$f', json(punkte)));
      s.setString('meinName', meinName);
    }
    notifyListeners();
  }

  void _sortieren() => termine.sort((a, b) => a.datum.compareTo(b.datum));

  // Termine

  Termin? termin(String id) {
    for (final t in termine) {
      if (t.id == id) return t;
    }
    return null;
  }

  void terminSpeichern(Termin t) {
    final i = termine.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      termine[i] = t;
    } else {
      termine.add(t);
    }
    _sortieren();
    speichern();
  }

  void terminLoeschen(String id) {
    termine.removeWhere((t) => t.id == id);
    dienstplan.removeWhere((d) => d.terminId == id);
    speichern();
  }

  // Dienstplan

  Dienst? dienst(String terminId) {
    for (final d in dienstplan) {
      if (d.terminId == terminId) return d;
    }
    return null;
  }

  Dienst dienstAnlegen(String terminId) {
    final d = dienst(terminId);
    if (d != null) return d;
    final neu = Dienst(terminId: terminId);
    dienstplan.add(neu);
    return neu;
  }

  // Fahrzeugkontrolle

  List<Pruefpunkt> kontrolle(String fahrzeug) =>
      kontrollen.putIfAbsent(fahrzeug, () => checkliste(fahrzeug));

  void kontrolleNeu(String fahrzeug) {
    kontrollen[fahrzeug] = checkliste(fahrzeug);
    speichern();
  }

  // Material

  void artikelSpeichern(Artikel a) {
    final i = material.indexWhere((x) => x.id == a.id);
    if (i >= 0) {
      material[i] = a;
    } else {
      material.add(a);
    }
    speichern();
  }

  void artikelLoeschen(String id) {
    material.removeWhere((a) => a.id == id);
    speichern();
  }
}

final daten = AppDaten();
