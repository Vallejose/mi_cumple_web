-- TOP 10 compartido de Level 32.
-- Pegalo en Supabase > SQL Editor > New query y tocá "Run".
create table if not exists public.scores (
  id    bigint generated always as identity primary key,
  name  text        not null check (char_length(btrim(name)) between 1 and 20),
  score integer     not null check (score between 1 and 5000),
  at    timestamptz not null default now()
);

alter table public.scores enable row level security;

-- Cualquiera con el link puede ver el ranking y sumar un puntaje.
-- Nadie puede editar ni borrar puntajes desde la página.
drop policy if exists "ver ranking" on public.scores;
create policy "ver ranking" on public.scores for select to anon using (true);
drop policy if exists "sumar puntaje" on public.scores;
create policy "sumar puntaje" on public.scores for insert to anon with check (true);

grant select, insert on public.scores to anon;
