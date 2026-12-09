# Bereitschaft DK – App für Android und iPhone

App der DRK-Bereitschaft Doberlug-Kirchhain, gebaut mit **Flutter**: ein Code für Android, iPhone und Browser.

## Was die App kann
- **Start:** Dank, nächster Termin, Termine, bei denen noch Leute fehlen
- **Termine** mit **Dienstplan**: wie viele Leute gebraucht werden, wer eingeteilt ist, Liste teilen
- **Fahrzeuge:** Fahrzeugkontrolle für KTW 1–4 und KdoW – abgeschlossene Berichte gehen an die Verwalter, **Materialliste** mit Ablaufdaten und Sollbestand
- **Mitmachen** und **Kontakt** (Telefon und E-Mail mit einem Tipp)

Alle Daten werden auf dem jeweiligen Handy gespeichert. Ein gemeinsamer Server kommt später.

## Aufbau
| Datei | Inhalt |
|---|---|
| `lib/main.dart` | Start der App, Farben, Tab-Leiste |
| `lib/modelle.dart` | Termin, Dienst, Prüfpunkt, Bericht, Artikel; Checkliste |
| `lib/daten.dart` | Laden und Speichern auf dem Gerät |
| `lib/hilfen.dart` | Datum, Farben, gemeinsame Bausteine |
| `lib/seiten/` | Die fünf Bereiche der App |

## Bauen
```
flutter build apk --release          # Android (APK-Datei)
flutter build web --release --no-web-resources-cdn   # Browser
flutter build ipa                    # iPhone – nur auf einem Mac mit Xcode
```
