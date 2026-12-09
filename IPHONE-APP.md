# iPhone-App über TestFlight

Die iPhone-App wird auf einem Mac bei GitHub gebaut und automatisch zu
TestFlight hochgeladen. Du brauchst dafür keinen eigenen Mac.

## Einmalig einrichten

### 1. Apple Developer Program
- App **„Apple Developer“** aus dem App Store laden → **Konto** → **Jetzt registrieren**.
- Als **Einzelperson** anmelden, 99 € pro Jahr. Die Freischaltung dauert meist 1–2 Tage.

### 2. App-Kennung anlegen
In Safari auf **developer.apple.com/account** (oben „aA“ → „Desktop-Website anfordern“):
- **Certificates, IDs & Profiles** → **Identifiers** → **+**
- **App IDs** → **App** → Continue
- Description: `Bereitschaft DK`
- Bundle ID: **Explicit** → `de.drk.doberlug.bereitschaftDk`
- Continue → Register

### 3. App in App Store Connect anlegen
Auf **appstoreconnect.apple.com** → **Apps** → **+** → **Neue App**:
- Plattform: iOS
- Name: zum Beispiel `Bereitschaft DK` (muss im ganzen App Store einmalig sein)
- Sprache: Deutsch
- Bundle-ID: `de.drk.doberlug.bereitschaftDk` auswählen
- SKU: `bereitschaft-dk`
- Zugriff: Voller Zugriff

### 4. API-Schlüssel für GitHub
In App Store Connect → **Benutzer und Zugriff** → **Integrationen** → **App Store Connect API**
→ **Team-Schlüssel** → **+**:
- Name: `GitHub`, Zugriff: **Admin**
- **Schlüssel-ID** und **Issuer-ID** notieren (stehen auf der Seite)
- **API-Schlüssel laden** – das geht nur **ein einziges Mal**! Die Datei `AuthKey_….p8` landet in „Dateien“ → Downloads.

Die **Team-ID** steht auf developer.apple.com/account unter **Mitgliedschaft**.

### 5. Geheimnisse bei GitHub eintragen
github.com/Chris-kel/bereitschaft-dk → **Settings** → **Secrets and variables** → **Actions**
→ **New repository secret**, viermal:

| Name | Inhalt |
| --- | --- |
| `APPLE_TEAM_ID` | Team-ID (10 Zeichen) |
| `ASC_KEY_ID` | Schlüssel-ID |
| `ASC_ISSUER_ID` | Issuer-ID (lang, mit Bindestrichen) |
| `ASC_PRIVATE_KEY` | kompletter Text der .p8-Datei, mit den Zeilen `-----BEGIN PRIVATE KEY-----` und `-----END PRIVATE KEY-----` |

Text der .p8-Datei auf dem iPhone: In „Dateien“ lange auf die Datei tippen → **Umbenennen** →
Endung `.txt` statt `.p8` → antippen → Text markieren → Kopieren.

**Diese Werte niemals in einen Chat oder eine E-Mail kopieren.** Wer sie hat, kann in deinem
Namen Apps hochladen. Nach dem Eintragen die Datei löschen.

## Neue Version hochladen
GitHub → **Actions** → **iPhone-App zu TestFlight** → **Run workflow**.
Nach etwa 15–25 Minuten ist der Build in App Store Connect unter **TestFlight** zu sehen.

## Kameraden einladen
In App Store Connect → App → **TestFlight**:
- **Externe Tests** → Gruppe „Bereitschaft“ anlegen → Build hinzufügen.
- Beim ersten Mal prüft Apple die App kurz (meist 1 Tag). Apple braucht dafür ein
  **Test-Konto**: In der App unter Konto → Mitglieder eine Test-Adresse freischalten,
  ein Konto damit anlegen und E-Mail + Passwort bei „Informationen zur Beta-App-Prüfung“ eintragen.
- Danach **Öffentlichen Link aktivieren** und den Link an die Kameraden schicken.
  Sie installieren zuerst die App **TestFlight**, dann öffnen sie den Link.

Jeder Build läuft nach **90 Tagen** ab. Rechtzeitig vorher einfach einen neuen hochladen.
