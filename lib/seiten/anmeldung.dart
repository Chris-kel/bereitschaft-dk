import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../daten.dart';
import '../hilfen.dart';

/// Anmelden oder Konto anlegen mit E-Mail und Passwort
class AnmeldeSeite extends StatefulWidget {
  const AnmeldeSeite({super.key});

  @override
  State<AnmeldeSeite> createState() => _AnmeldeSeiteState();
}

class _AnmeldeSeiteState extends State<AnmeldeSeite> {
  final email = TextEditingController();
  final passwort = TextEditingController();
  bool neu = false;
  bool arbeitet = false;
  String? meldung;

  Future<void> los() async {
    final e = email.text.trim().toLowerCase();
    final p = passwort.text;
    if (!e.contains('@') || p.length < 8) {
      setState(() => meldung = 'Bitte E-Mail-Adresse und ein Passwort mit mindestens 8 Zeichen eingeben.');
      return;
    }
    setState(() {
      arbeitet = true;
      meldung = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (neu) {
        final r = await auth.signUp(email: e, password: p);
        if (r.session == null) {
          meldung = 'Konto angelegt. Bitte bestätige deine E-Mail-Adresse über den Link, den du bekommen hast, und melde dich dann an.';
        }
      } else {
        await auth.signInWithPassword(email: e, password: p);
      }
    } on AuthException catch (x) {
      final m = x.message.toLowerCase();
      if (m.contains('invalid login')) {
        meldung = 'E-Mail oder Passwort stimmt nicht. Noch kein Konto? Tippe unten auf „Neues Konto anlegen“.';
      } else if (m.contains('already registered') || m.contains('already been registered')) {
        meldung = 'Für diese E-Mail gibt es schon ein Konto. Bitte melde dich an.';
      } else if (m.contains('password')) {
        meldung = 'Das Passwort ist zu schwach. Bitte nimm ein längeres.';
      } else {
        meldung = 'Das hat nicht geklappt: ${x.message}';
      }
    } catch (_) {
      meldung = 'Keine Verbindung zum Server. Bitte prüfe dein Internet.';
    }
    if (mounted) setState(() => arbeitet = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(20),
              shrinkWrap: true,
              children: [
                const Center(
                  child: CircleAvatar(radius: 34, backgroundColor: rot, child: Icon(Icons.add, color: Colors.white, size: 44)),
                ),
                const SizedBox(height: 14),
                const Text('Bereitschaft DK',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  neu ? 'Neues Konto anlegen' : 'Bitte melde dich an',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.black54),
                ),
                const SizedBox(height: 24),
                Abschnitt(kinder: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(hintText: 'E-Mail-Adresse', icon: Icon(Icons.mail_outline)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: passwort,
                      obscureText: true,
                      autofillHints: [neu ? AutofillHints.newPassword : AutofillHints.password],
                      onSubmitted: (_) => los(),
                      decoration: InputDecoration(
                        hintText: neu ? 'Passwort (mindestens 8 Zeichen)' : 'Passwort',
                        icon: const Icon(Icons.lock_outline),
                      ),
                    ),
                  ),
                ]),
                if (meldung != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(meldung!, style: const TextStyle(color: rot)),
                  ),
                FilledButton(
                  onPressed: arbeitet ? null : los,
                  style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(50)),
                  child: arbeitet
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(neu ? 'Konto anlegen' : 'Anmelden'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    neu = !neu;
                    meldung = null;
                  }),
                  style: TextButton.styleFrom(foregroundColor: rot),
                  child: Text(neu ? 'Ich habe schon ein Konto' : 'Neues Konto anlegen'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Nach dem Anlegen muss dich die Bereitschaftsleitung in der App freischalten. '
                  'Passwort vergessen? Melde dich bei der Bereitschaftsleitung.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Angemeldet, aber (noch) nicht freigeschaltet
class FreischaltSeite extends StatefulWidget {
  const FreischaltSeite({super.key});

  @override
  State<FreischaltSeite> createState() => _FreischaltSeiteState();
}

class _FreischaltSeiteState extends State<FreischaltSeite> {
  final name = TextEditingController();
  bool arbeitet = false;

  @override
  Widget build(BuildContext context) {
    final erster = !daten.gibtMitglieder;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(20),
              shrinkWrap: true,
              children: [
                Icon(erster ? Icons.verified_user : Icons.hourglass_top, size: 56, color: rot),
                const SizedBox(height: 14),
                Text(
                  erster ? 'Willkommen!' : 'Noch nicht freigeschaltet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  erster
                      ? 'Du bist der erste Mensch auf dem Server. Wenn du weitermachst, wirst du Verwalter und kannst danach die anderen freischalten.'
                      : 'Du bist angemeldet als ${daten.meineEmail}. Bitte sag der Bereitschaftsleitung, '
                          'dass sie genau diese E-Mail-Adresse in der App freischaltet. Danach tippst du auf „Nochmal prüfen“.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),
                if (erster) ...[
                  Abschnitt(kinder: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(controller: name, decoration: const InputDecoration(hintText: 'Dein Name, z. B. Anna Schmidt')),
                    ),
                  ]),
                  FilledButton(
                    onPressed: arbeitet
                        ? null
                        : () async {
                            setState(() => arbeitet = true);
                            await daten.alsErsterBeitreten(name.text.trim());
                            if (mounted) setState(() => arbeitet = false);
                          },
                    style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(50)),
                    child: const Text('Als Verwalter starten'),
                  ),
                ] else
                  FilledButton(
                    onPressed: () => daten.verbinden(),
                    style: FilledButton.styleFrom(backgroundColor: rot, minimumSize: const Size.fromHeight(50)),
                    child: const Text('Nochmal prüfen'),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => daten.abmelden(),
                  style: TextButton.styleFrom(foregroundColor: rot),
                  child: const Text('Abmelden'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
