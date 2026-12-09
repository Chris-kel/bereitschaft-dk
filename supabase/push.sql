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
