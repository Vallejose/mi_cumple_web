-- =====================================================================
-- Level 32 · Seguridad · ARCHIVO 1 de 3: mirar y limpiar
-- Supabase > SQL Editor > New query. Corré cada PASO por separado.
-- No cambia reglas: la página que está en uso sigue igual.
-- =====================================================================


-- PASO 1A · MIRAR (no cambia nada): últimos 50 puntajes
select id, name, score, at from public.scores order by at desc limit 50;

-- PASO 1B · MIRAR filas sospechosas: símbolos raros, palabras de SQL/HTML,
-- puntajes imposibles (más de 1000) o fechas inventadas (en el futuro).
select 'scores' as tabla, id, name, score::text as dato, at from public.scores
where name ~ '[<>{}\[\]\\/;"`$=%*|^~]'
   or name ~* '(select|insert|update|delete|drop|union|script|alert|onerror|--|inject)'
   or score > 1000
   or at > now() + interval '5 minutes'
union all
select 'confirmaciones', id, name, va::text, at from public.confirmaciones
where name ~ '[<>{}\[\]\\/;"`$=%*|^~]'
   or name ~* '(select|insert|update|delete|drop|union|script|alert|onerror|--|inject)'
   or at > now() + interval '5 minutes'
order by at desc;


-- PASO 2 · BORRAR lo sospechoso (mismo filtro del paso 1B).
-- Mirá antes la lista del 1B: si aparece alguien real, borrá a mano en vez de esto.
delete from public.scores
where name ~ '[<>{}\[\]\\/;"`$=%*|^~]'
   or name ~* '(select|insert|update|delete|drop|union|script|alert|onerror|--|inject)'
   or score > 1000
   or at > now() + interval '5 minutes';

delete from public.confirmaciones
where name ~ '[<>{}\[\]\\/;"`$=%*|^~]'
   or name ~* '(select|insert|update|delete|drop|union|script|alert|onerror|--|inject)'
   or at > now() + interval '5 minutes';

-- Para borrar una fila puntual:  delete from public.scores where id = 123;
