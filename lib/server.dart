// Zugang zum gemeinsamen Server (Supabase).
//
// Die Adresse und der öffentliche Schlüssel dürfen in der App stehen:
// Wer was sehen und ändern darf, regelt die Datenbank selbst
// (siehe supabase/schema.sql). Nur freigeschaltete Mitglieder kommen an die Daten.

const serverUrl = '';
const serverSchluessel = '';

bool get serverEingerichtet => serverUrl.isNotEmpty && serverSchluessel.isNotEmpty;
