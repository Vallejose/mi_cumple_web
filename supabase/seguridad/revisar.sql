-- =====================================================================
-- Level 32 · Seguridad · CHEQUEO (no cambia nada). Corré cuando quieras.
-- =====================================================================

-- A) ¿Qué puede hacer cada rol en cada tabla del esquema public?
--    Después del archivo 2: anon = SELECT en scores + INSERT por columnas.
--    Después del archivo 3: anon = solo SELECT en scores.
select table_name, grantee, string_agg(privilege_type, ', ' order by privilege_type) as permisos
from information_schema.role_table_grants
where table_schema = 'public' and grantee in ('anon', 'authenticated')
group by 1, 2 order by 1, 2;

select table_name, column_name, grantee, privilege_type
from information_schema.column_privileges
where table_schema = 'public' and grantee in ('anon', 'authenticated') and privilege_type = 'INSERT'
order by 1, 2;

-- B) ¿Todas las tablas tienen RLS (candado) prendido? Tiene que decir true en todas.
select relname as tabla, relrowsecurity as rls
from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r';

-- C) Reglas (policies) activas
select tablename, policyname, cmd, roles, qual, with_check from pg_policies where schemaname = 'public';

-- D) Funciones que la página (anon) puede llamar. Solo deberían aparecer
--    empezar_partida y guardar_puntaje.
select p.proname
from pg_proc p
where p.pronamespace = 'public'::regnamespace
  and has_function_privilege('anon', p.oid, 'execute')
  and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e');

-- E) Esquemas que la API publica. "net" y "vault" NO deberían estar.
--    (Settings > API > Exposed schemas; normalmente: public, graphql_public)
select current_setting('pgrst.db_schemas', true) as esquemas_api;
