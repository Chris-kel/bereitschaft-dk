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
