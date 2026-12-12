-- Datenbank der App "Bereitschaft DK" (Supabase / PostgreSQL)
-- Gemeinsam für alle: Termine mit Dienstplan und die Materialliste.
-- Lesen und Schreiben dürfen nur freigeschaltete Mitglieder.

-- Wer darf rein? Verwalter schalten E-Mail-Adressen frei.
create table if not exists public.mitglieder (
  email text primary key check (email = lower(email)),
  name text not null default '',
  verwalter boolean not null default false,
  erstellt timestamptz not null default now()
);

create table if not exists public.termine (
  id uuid primary key default gen_random_uuid(),
  titel text not null,
  datum date not null,
  uhrzeit text not null default '',
  ort text not null default '',
  art text not null default 'Dienst',
  bedarf integer not null default 0 check (bedarf >= 0),
  erstellt timestamptz not null default now()
);

create table if not exists public.einteilungen (
  id uuid primary key default gen_random_uuid(),
  termin_id uuid not null references public.termine(id) on delete cascade,
  name text not null,
  funktion text not null,
  erstellt timestamptz not null default now()
);
create index if not exists einteilungen_termin on public.einteilungen(termin_id);

create table if not exists public.material (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  fahrzeug text not null,
  ist integer not null default 0 check (ist >= 0),
  soll integer not null default 0 check (soll >= 0),
  ablauf date,
  erstellt timestamptz not null default now()
);

-- Die App (angemeldete Nutzer) darf die Tabellen ansprechen; was sie sieht, regeln die Zugriffsregeln unten.
-- Nicht angemeldete Besucher bekommen gar keinen Zugriff.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.mitglieder, public.termine, public.einteilungen, public.material to authenticated;
revoke all on public.mitglieder, public.termine, public.einteilungen, public.material from anon;

-- Hilfsfunktionen für die Zugriffsregeln
create or replace function public.meine_email() returns text
language sql stable as $$ select lower(coalesce(auth.jwt() ->> 'email', '')) $$;

create or replace function public.ist_mitglied() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.mitglieder where email = public.meine_email())
$$;

create or replace function public.ist_verwalter() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.mitglieder where email = public.meine_email() and verwalter)
$$;

-- Der erste angemeldete Mensch wird Verwalter, solange es noch niemanden gibt.
create or replace function public.als_erster_beitreten(anzeigename text) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if public.meine_email() = '' then
    return false;
  end if;
  lock table public.mitglieder in exclusive mode;
  if exists (select 1 from public.mitglieder) then
    return false;
  end if;
  insert into public.mitglieder (email, name, verwalter) values (public.meine_email(), coalesce(anzeigename, ''), true);
  return true;
end $$;

-- Gibt es schon Mitglieder? (für den Anmeldebildschirm)
create or replace function public.hat_mitglieder() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.mitglieder)
$$;

-- Jeder darf seinen eigenen Anzeigenamen ändern.
create or replace function public.mein_name_setzen(neuer_name text) returns void
language sql security definer set search_path = public as $$
  update public.mitglieder set name = coalesce(neuer_name, '') where email = public.meine_email()
$$;

revoke all on function public.als_erster_beitreten(text) from public, anon;
revoke all on function public.mein_name_setzen(text) from public, anon;
grant execute on function public.als_erster_beitreten(text) to authenticated;
grant execute on function public.mein_name_setzen(text) to authenticated;
grant execute on function public.hat_mitglieder() to authenticated;

-- Zugriffsregeln (Row Level Security)
alter table public.mitglieder enable row level security;
alter table public.termine enable row level security;
alter table public.einteilungen enable row level security;
alter table public.material enable row level security;

drop policy if exists "Mitglieder sehen Mitglieder" on public.mitglieder;
create policy "Mitglieder sehen Mitglieder" on public.mitglieder
  for select to authenticated using (public.ist_mitglied());
drop policy if exists "Verwalter verwalten Mitglieder" on public.mitglieder;
create policy "Verwalter verwalten Mitglieder" on public.mitglieder
  for all to authenticated using (public.ist_verwalter()) with check (public.ist_verwalter());

drop policy if exists "Mitglieder: Termine" on public.termine;
create policy "Mitglieder: Termine" on public.termine
  for all to authenticated using (public.ist_mitglied()) with check (public.ist_mitglied());
drop policy if exists "Mitglieder: Einteilungen" on public.einteilungen;
create policy "Mitglieder: Einteilungen" on public.einteilungen
  for all to authenticated using (public.ist_mitglied()) with check (public.ist_mitglied());
drop policy if exists "Mitglieder: Material" on public.material;
create policy "Mitglieder: Material" on public.material
  for all to authenticated using (public.ist_mitglied()) with check (public.ist_mitglied());

-- Änderungen sofort an alle Handys schicken (Realtime)
do $$
declare t text;
begin
  foreach t in array array['termine', 'einteilungen', 'material', 'mitglieder'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- Kontrollberichte: Mitglieder geben ab, Verwalter sehen alle.
create table if not exists public.berichte (
  id uuid primary key default gen_random_uuid(),
  fahrzeug text not null,
  zeit timestamptz not null default now(),
  pruefer text not null default '',
  pruefer_email text not null default public.meine_email(),
  text text not null,
  maengel integer not null default 0 check (maengel >= 0),
  erledigt boolean not null default false
);
grant select, insert, update, delete on public.berichte to authenticated;
revoke all on public.berichte from anon;
alter table public.berichte enable row level security;

drop policy if exists "Berichte abgeben" on public.berichte;
create policy "Berichte abgeben" on public.berichte for insert to authenticated
  with check (public.ist_mitglied() and pruefer_email = public.meine_email());
drop policy if exists "Berichte lesen" on public.berichte;
create policy "Berichte lesen" on public.berichte for select to authenticated
  using (public.ist_verwalter() or (public.ist_mitglied() and pruefer_email = public.meine_email()));
drop policy if exists "Verwalter bearbeiten Berichte" on public.berichte;
create policy "Verwalter bearbeiten Berichte" on public.berichte for update to authenticated
  using (public.ist_verwalter()) with check (public.ist_verwalter());
drop policy if exists "Verwalter loeschen Berichte" on public.berichte;
create policy "Verwalter loeschen Berichte" on public.berichte for delete to authenticated
  using (public.ist_verwalter());

do $$
begin
  if not exists (select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'berichte') then
    alter publication supabase_realtime add table public.berichte;
  end if;
end $$;

-- Push-Benachrichtigungen über ntfy (ntfy.sh): bei jedem Bericht mit Mängeln.
-- Das geheime Thema (wie ein Kanalname) kennen nur Verwalter; es steht nicht im Code.
create extension if not exists pg_net with schema extensions;

create table if not exists public.einstellungen (
  schluessel text primary key,
  wert text not null
);
revoke all on public.einstellungen from anon, authenticated;
alter table public.einstellungen enable row level security;

create or replace function public.push_thema() returns text
language sql stable security definer set search_path = public as $$
  select case when public.ist_verwalter()
    then (select wert from public.einstellungen where schluessel = 'ntfy_thema') end
$$;

create or replace function public.push_thema_setzen(thema text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.ist_verwalter() then
    raise exception 'Nur für Verwalter' using errcode = '42501';
  end if;
  if coalesce(thema, '') = '' then
    delete from public.einstellungen where schluessel = 'ntfy_thema';
  elsif thema !~ '^[A-Za-z0-9_-]{20,64}$' then
    raise exception 'Ungültiges Thema';
  else
    insert into public.einstellungen (schluessel, wert) values ('ntfy_thema', thema)
    on conflict (schluessel) do update set wert = excluded.wert;
  end if;
end $$;

create or replace function public.push_senden(titel text, nachricht text, prio integer) returns boolean
language plpgsql security definer set search_path = public as $$
declare t text;
begin
  select wert into t from public.einstellungen where schluessel = 'ntfy_thema';
  if t is null then
    return false;
  end if;
  perform net.http_post(
    url := 'https://ntfy.sh/',
    body := jsonb_build_object(
      'topic', t, 'title', titel, 'message', nachricht, 'priority', prio,
      'tags', jsonb_build_array('rotating_light'),
      'click', 'https://chris-kel.github.io/bereitschaft-dk/')
  );
  return true;
end $$;

create or replace function public.push_test() returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if not public.ist_verwalter() then
    raise exception 'Nur für Verwalter' using errcode = '42501';
  end if;
  return public.push_senden('Bereitschaft DK', 'Test: Die Push-Benachrichtigungen funktionieren.', 3);
end $$;

create or replace function public.bericht_gemeldet() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.maengel > 0 then
    begin
      perform public.push_senden(
        new.fahrzeug || ': ' || new.maengel || case when new.maengel = 1 then ' Mangel' else ' Mängel' end,
        'Gemeldet von ' || coalesce(nullif(new.pruefer, ''), 'einem Mitglied') || '. Tippen, um die App zu öffnen.',
        4);
    exception when others then
      raise warning 'Push fehlgeschlagen: %', sqlerrm; -- Der Bericht wird trotzdem gespeichert
    end;
  end if;
  return new;
end $$;

drop trigger if exists bericht_gemeldet on public.berichte;
create trigger bericht_gemeldet after insert on public.berichte
  for each row execute function public.bericht_gemeldet();

revoke all on function public.push_senden(text, text, integer) from public, anon, authenticated;
revoke all on function public.bericht_gemeldet() from public, anon, authenticated;
revoke all on function public.push_thema() from public, anon;
revoke all on function public.push_thema_setzen(text) from public, anon;
revoke all on function public.push_test() from public, anon;
grant execute on function public.push_thema() to authenticated;
grant execute on function public.push_thema_setzen(text) to authenticated;
grant execute on function public.push_test() to authenticated;

-- Push über ntfy an alle Mitglieder, wenn ein neuer Termin eingetragen wird.
-- Eigenes Thema (getrennt vom Mängel-Thema der Verwalter); jedes Mitglied kann es in der App abrufen.

create or replace function public.ntfy_senden(thema text, titel text, nachricht text, prio integer, tag text)
returns void language plpgsql security definer set search_path = public as $$
begin
  perform net.http_post(
    url := 'https://ntfy.sh/',
    body := jsonb_build_object(
      'topic', thema, 'title', titel, 'message', nachricht, 'priority', prio,
      'tags', jsonb_build_array(tag),
      'click', 'https://chris-kel.github.io/bereitschaft-dk/')
  );
end $$;

-- Liefert das Termin-Thema; beim ersten Abruf wird es zufällig erzeugt.
create or replace function public.termine_thema() returns text
language plpgsql security definer set search_path = public as $$
declare t text;
begin
  if not public.ist_mitglied() then
    return null;
  end if;
  select wert into t from public.einstellungen where schluessel = 'ntfy_termine';
  if t is null then
    insert into public.einstellungen (schluessel, wert)
    values ('ntfy_termine', 'bereitschaft-dk-termine-' || replace(gen_random_uuid()::text, '-', ''))
    on conflict (schluessel) do nothing;
    select wert into t from public.einstellungen where schluessel = 'ntfy_termine';
  end if;
  return t;
end $$;

-- Verwalter: neues Thema, falls das alte in falsche Hände geraten ist
create or replace function public.termine_thema_erneuern() returns text
language plpgsql security definer set search_path = public as $$
begin
  if not public.ist_verwalter() then
    raise exception 'Nur für Verwalter' using errcode = '42501';
  end if;
  delete from public.einstellungen where schluessel = 'ntfy_termine';
  return public.termine_thema();
end $$;

-- Verwalter: Test an alle, die das Termin-Thema abonniert haben
create or replace function public.termine_push_test() returns boolean
language plpgsql security definer set search_path = public as $$
declare t text;
begin
  if not public.ist_verwalter() then
    raise exception 'Nur für Verwalter' using errcode = '42501';
  end if;
  t := public.termine_thema();
  perform public.ntfy_senden(t, 'Bereitschaft DK', 'Test: Benachrichtigungen bei neuen Terminen funktionieren.', 3, 'date');
  return true;
end $$;

-- Einmal pro Speichervorgang: ein neuer Termin mit Details, mehrere (z. B. beim Hochladen alter Daten) zusammengefasst.
-- Vergangene Termine lösen nichts aus.
create or replace function public.termine_gemeldet() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  t text;
  n integer;
  r record;
  wann text;
begin
  select wert into t from public.einstellungen where schluessel = 'ntfy_termine';
  if t is null then
    return null;
  end if;
  select count(*) into n from neu where datum >= current_date;
  if n = 0 then
    return null;
  end if;
  begin
    if n = 1 then
      select * into r from neu where datum >= current_date;
      wann := (array['So','Mo','Di','Mi','Do','Fr','Sa'])[extract(dow from r.datum)::int + 1]
        || ', ' || to_char(r.datum, 'DD.MM.YYYY');
      if r.uhrzeit <> '' then
        wann := wann || ', ' || r.uhrzeit || ' Uhr';
      end if;
      if r.ort <> '' then
        wann := wann || ' · ' || r.ort;
      end if;
      perform public.ntfy_senden(t, r.art || ': ' || r.titel,
        wann || E'\nTippen, um die App zu öffnen und dich einzutragen.', 3, 'date');
    else
      perform public.ntfy_senden(t, n || ' neue Termine',
        'Im Dienstplan stehen neue Termine. Tippen, um die App zu öffnen.', 3, 'date');
    end if;
  exception when others then
    raise warning 'Push fehlgeschlagen: %', sqlerrm; -- Der Termin wird trotzdem gespeichert
  end;
  return null;
end $$;

drop trigger if exists termine_gemeldet on public.termine;
create trigger termine_gemeldet after insert on public.termine
  referencing new table as neu
  for each statement execute function public.termine_gemeldet();

revoke all on function public.ntfy_senden(text, text, text, integer, text) from public, anon, authenticated;
revoke all on function public.termine_gemeldet() from public, anon, authenticated;
revoke all on function public.termine_thema() from public, anon;
revoke all on function public.termine_thema_erneuern() from public, anon;
revoke all on function public.termine_push_test() from public, anon;
grant execute on function public.termine_thema() to authenticated;
grant execute on function public.termine_thema_erneuern() to authenticated;
grant execute on function public.termine_push_test() to authenticated;
