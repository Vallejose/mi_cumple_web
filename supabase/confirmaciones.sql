-- Confirmaciones de Level 32 + aviso a Telegram.
-- Antes de correr esto, guardá dos secretos en Supabase > Vault:
--   telegram_token    -> el token que te dio @BotFather
--   telegram_chat_id  -> tu número de chat (ver README)
-- Después pegá este archivo en SQL Editor > New query y tocá "Run".

create extension if not exists pg_net;

create table if not exists public.confirmaciones (
  id   bigint generated always as identity primary key,
  name text        not null check (char_length(btrim(name)) between 1 and 40),
  va   boolean     not null default true,
  at   timestamptz not null default now()
);

alter table public.confirmaciones enable row level security;

-- Desde la página solo se puede agregar una confirmación: nadie puede leer la lista ni borrarla.
-- La lista la ves vos en Table Editor > confirmaciones.
drop policy if exists "confirmar" on public.confirmaciones;
create policy "confirmar" on public.confirmaciones for insert to anon with check (true);
grant insert on public.confirmaciones to anon;

-- Cada confirmación nueva te manda un mensaje por Telegram.
create or replace function public.avisar_telegram()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  tok  text;
  chat text;
  txt  text;
begin
  select decrypted_secret into tok  from vault.decrypted_secrets where name = 'telegram_token';
  select decrypted_secret into chat from vault.decrypted_secrets where name = 'telegram_chat_id';
  if tok is null or chat is null then
    return new;
  end if;
  txt := case when new.va
    then '🎮 Jugador ' || new.name || ' listo para el Level 32.'
    else '👾 Game over para ' || new.name || ': no llega a la fiesta.'
  end;
  perform net.http_post(
    url     := 'https://api.telegram.org/bot' || tok || '/sendMessage',
    body    := jsonb_build_object('chat_id', chat, 'text', txt),
    headers := '{"Content-Type": "application/json"}'::jsonb
  );
  return new;
end;
$$;

revoke all on function public.avisar_telegram() from public, anon, authenticated;

drop trigger if exists avisar_telegram on public.confirmaciones;
create trigger avisar_telegram
  after insert on public.confirmaciones
  for each row execute function public.avisar_telegram();
