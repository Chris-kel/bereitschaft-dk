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
