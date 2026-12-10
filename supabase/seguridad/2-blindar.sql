-- =====================================================================
-- Level 32 · Seguridad · ARCHIVO 2 de 3: blindar la base
-- Corré el ARCHIVO 1 antes (si quedan filas raras, este falla al poner reglas).
-- Pegá TODO este archivo de una vez en SQL Editor y tocá "Run".
--
-- Es compatible con la página que está en uso hoy: sigue pudiendo guardar
-- puntajes y confirmaciones. Además deja lista la "puerta nueva" con ficha
-- de partida que usa la página nueva.
-- =====================================================================


-- 1) PERMISOS: Supabase le da TODO a los usuarios anónimos por defecto
--    (ver, agregar, editar, borrar, vaciar). Lo dejamos en lo mínimo.
revoke all on public.scores, public.confirmaciones from anon, authenticated;

-- Ranking: se puede ver. Agregar, solo nombre y puntaje (la fecha la pone la base).
grant select on public.scores to anon;
grant insert (name, score) on public.scores to anon;

-- Confirmaciones: solo agregar nombre y si va. Nadie puede leer la lista desde afuera.
grant insert (name, va) on public.confirmaciones to anon;


-- 2) REGLAS para lo que entre (nombres sin símbolos, puntaje 1 a 1000)
alter table public.scores drop constraint if exists scores_score_check;
alter table public.scores add constraint scores_score_check check (score between 1 and 1000);
alter table public.scores drop constraint if exists scores_name_chars;
alter table public.scores add constraint scores_name_chars
  check (name !~ '[<>{}\[\]\\/;"`$=%*|^~[:cntrl:]​-‏‪-‮⁠-⁩﻿]');
alter table public.confirmaciones drop constraint if exists confirmaciones_name_chars;
alter table public.confirmaciones add constraint confirmaciones_name_chars
  check (name !~ '[<>{}\[\]\\/;"`$=%*|^~[:cntrl:]​-‏‪-‮⁠-⁩﻿]');


-- 3) FRENOS de velocidad. La fecha SIEMPRE la pone la base: antes se podía
--    mandar una fecha vieja inventada y así saltearse cualquier límite.
create or replace function public.limitar_scores()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.at   := now();
  new.name := btrim(new.name);
  if (select count(*) from public.scores where at > now() - interval '1 minute') >= 30
     or (select count(*) from public.scores
         where lower(name) = lower(new.name) and at > now() - interval '1 minute') >= 3 then
    raise exception 'Demasiados intentos. Probá en un rato.';
  end if;
  return new;
end $$;
drop trigger if exists limitar_scores on public.scores;
create trigger limitar_scores before insert on public.scores
  for each row execute function public.limitar_scores();

-- Confirmaciones: como mucho 10 cada 10 minutos en total, y el mismo nombre
-- con la misma respuesta una vez por día (cambiar de "voy" a "no voy" sí se puede).
-- Así no te pueden llenar Telegram de mensajes.
create or replace function public.limitar_confirmaciones()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.at   := now();
  new.name := btrim(new.name);
  if (select count(*) from public.confirmaciones where at > now() - interval '10 minutes') >= 10
     or exists (select 1 from public.confirmaciones
                where lower(name) = lower(new.name) and va = new.va
                  and at > now() - interval '1 day') then
    raise exception 'Demasiados intentos. Probá en un rato.';
  end if;
  return new;
end $$;
drop trigger if exists limitar_confirmaciones on public.confirmaciones;
create trigger limitar_confirmaciones before insert on public.confirmaciones
  for each row execute function public.limitar_confirmaciones();


-- 4) PUERTA NUEVA para puntajes: "ficha de partida".
--    Al tocar JUGAR la página pide una ficha. Al guardar, la devuelve con el puntaje.
--    La base controla: que la ficha exista, que se use una sola vez, y que el
--    puntaje sea posible para el tiempo que pasó (el juego da como mucho ~4 puntos
--    por segundo; dejamos 4,5 por segundo + 20 de margen).
create table if not exists public.partidas (
  id     uuid primary key default gen_random_uuid(),
  ip     text,                       -- huella (md5) de la IP, no la IP en sí
  empezo timestamptz not null default now(),
  usada  boolean not null default false
);
alter table public.partidas enable row level security;
revoke all on public.partidas from public, anon, authenticated;
create index if not exists partidas_empezo on public.partidas (empezo);

-- IP de quien llama (si Supabase la manda). Es un freno extra, no una garantía.
create or replace function public.ip_cliente()
returns text language sql stable set search_path = '' as $$
  select nullif(btrim(coalesce(
    nullif(current_setting('request.headers', true), '')::json ->> 'cf-connecting-ip',
    split_part(nullif(current_setting('request.headers', true), '')::json ->> 'x-forwarded-for', ',', 1)
  )), '')
$$;

create or replace function public.empezar_partida()
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_ip text := md5(coalesce(public.ip_cliente(), ''));
  v_id uuid;
begin
  delete from public.partidas where empezo < now() - interval '1 day';
  if (select count(*) from public.partidas where empezo > now() - interval '1 minute') >= 120
     or (public.ip_cliente() is not null and
         (select count(*) from public.partidas
          where ip = v_ip and empezo > now() - interval '10 minutes') >= 40) then
    raise exception 'Demasiadas partidas. Probá en un rato.';
  end if;
  insert into public.partidas (ip) values (v_ip) returning id into v_id;
  return v_id;
end $$;

create or replace function public.guardar_puntaje(p_partida uuid, p_nombre text, p_puntaje integer)
returns timestamptz language plpgsql security definer set search_path = '' as $$
declare
  v_empezo timestamptz;
  v_usada  boolean;
  v_seg    numeric;
  v_at     timestamptz;
begin
  select empezo, usada into v_empezo, v_usada
    from public.partidas where id = p_partida for update;
  if not found or v_usada then
    raise exception 'Partida no válida.';
  end if;
  v_seg := extract(epoch from now() - v_empezo);
  if v_seg > 3600 then
    raise exception 'Partida vencida.';
  end if;
  if p_puntaje is null or p_puntaje < 1 or p_puntaje > 1000
     or p_puntaje > 20 + 4.5 * v_seg then
    raise exception 'Puntaje no válido.';
  end if;
  update public.partidas set usada = true where id = p_partida;
  insert into public.scores (name, score) values (p_nombre, p_puntaje)
    returning at into v_at;
  return v_at;
end $$;

-- Solo estas dos funciones quedan abiertas a la página; el resto, cerradas.
revoke all on function public.ip_cliente() from public, anon, authenticated;
revoke all on function public.empezar_partida() from public, anon, authenticated;
revoke all on function public.guardar_puntaje(uuid, text, integer) from public, anon, authenticated;
revoke all on function public.limitar_scores() from public, anon, authenticated;
revoke all on function public.limitar_confirmaciones() from public, anon, authenticated;
revoke all on function public.avisar_telegram() from public, anon, authenticated;
grant execute on function public.empezar_partida() to anon;
grant execute on function public.guardar_puntaje(uuid, text, integer) to anon;

notify pgrst, 'reload schema';
