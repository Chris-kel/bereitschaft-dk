// Zugangsdaten zum gemeinsamen Supabase-Server.
// Beide Werte sind öffentlich (Publishable key) und dürfen in der App stehen.
// Den Secret key niemals hier eintragen!
const serverUrl = 'https://vumjhmpanhpxnimvslzd.supabase.co';
const serverSchluessel = 'sb_publishable_0ZD7yS2fYBJamKirIJ0v_w_1GOvKceV';

bool get serverEingerichtet => serverUrl.isNotEmpty && serverSchluessel.isNotEmpty;
