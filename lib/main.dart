import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'daten.dart';
import 'hilfen.dart';
import 'seiten/anmeldung.dart';
import 'seiten/fahrzeuge.dart';
import 'seiten/kontakt.dart';
import 'seiten/mitmachen.dart';
import 'seiten/start.dart';
import 'seiten/termine.dart';
import 'server.dart';

// Bereitschaft Doberlug-Kirchhain
// Ortsverband im DRK-Kreisverband Lausitz

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await daten.laden();
  await Supabase.initialize(url: serverUrl, publishableKey: serverSchluessel);
  Supabase.instance.client.auth.onAuthStateChange.listen((zustand) {
    final e = zustand.event;
    if (e == AuthChangeEvent.signedIn) {
      if (daten.verbindung == Verbindung.abgemeldet) daten.verbinden();
    } else if (e == AuthChangeEvent.signedOut) {
      daten.verbinden();
    }
  });
  if (Supabase.instance.client.auth.currentSession != null) {
    daten.verbinden();
  }
  runApp(const BereitschaftApp());
}

final meldungen = GlobalKey<ScaffoldMessengerState>();

class BereitschaftApp extends StatelessWidget {
  const BereitschaftApp({super.key});

  @override
  Widget build(BuildContext context) {
    final farben = ColorScheme.fromSeed(seedColor: rot, primary: rot, surface: const Color(0xFFF2F2F7));
    return MaterialApp(
      title: 'Bereitschaft DK',
      debugShowCheckedModeBanner: false,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: farben,
        scaffoldBackgroundColor: const Color(0xFFF2F2F7),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF2F2F7), scrolledUnderElevation: 0),
        cardTheme: const CardThemeData(color: Colors.white, elevation: 0),
        inputDecorationTheme: const InputDecorationTheme(border: InputBorder.none),
      ),
      scaffoldMessengerKey: meldungen,
      home: const Eingang(),
    );
  }
}

/// Zeigt je nach Anmeldung die Anmeldung, die Freischalt-Seite oder die App
class Eingang extends StatefulWidget {
  const Eingang({super.key});

  @override
  State<Eingang> createState() => _EingangState();
}

class _EingangState extends State<Eingang> {
  void zeigeFehler() {
    final f = daten.fehler.value;
    if (f == null) return;
    daten.fehler.value = null;
    meldungen.currentState?.showSnackBar(SnackBar(content: Text(f), backgroundColor: Colors.black87));
  }

  @override
  void initState() {
    super.initState();
    daten.fehler.addListener(zeigeFehler);
  }

  @override
  void dispose() {
    daten.fehler.removeListener(zeigeFehler);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: daten,
      builder: (context, _) {
        switch (daten.verbindung) {
          case Verbindung.abgemeldet:
            return const AnmeldeSeite();
          case Verbindung.laedt:
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: rot)));
          case Verbindung.nichtFreigeschaltet:
            return const FreischaltSeite();
          case Verbindung.bereit:
            return const Hauptseite();
        }
      },
    );
  }
}

class Hauptseite extends StatefulWidget {
  const Hauptseite({super.key});

  @override
  State<Hauptseite> createState() => _HauptseiteState();
}

class _HauptseiteState extends State<Hauptseite> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [StartSeite(), TermineSeite(), FahrzeugeSeite(), MitmachenSeite(), KontaktSeite()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        backgroundColor: Colors.white,
        indicatorColor: rot.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: rot), label: 'Start'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month, color: rot), label: 'Termine'),
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), selectedIcon: Icon(Icons.fact_check, color: rot), label: 'Fahrzeuge'),
          NavigationDestination(icon: Icon(Icons.person_add_alt), selectedIcon: Icon(Icons.person_add_alt_1, color: rot), label: 'Mitmachen'),
          NavigationDestination(icon: Icon(Icons.phone_outlined), selectedIcon: Icon(Icons.phone, color: rot), label: 'Kontakt'),
        ],
      ),
    );
  }
}
