-- =====================================================================
-- Level 32 · Seguridad · ARCHIVO 3 de 3: cerrar la puerta vieja
--
-- ¡OJO CON EL ORDEN! Corré esto SOLO DESPUÉS de que la página nueva esté
-- en main (la que pide ficha de partida). Si lo corrés antes, la página
-- vieja deja de poder subir puntajes al TOP 10 compartido.
--
-- Después de esto, la única forma de sumar un puntaje es con ficha de partida:
-- el truco del POST directo a /rest/v1/scores deja de funcionar.
-- =====================================================================

revoke insert on public.scores from anon, authenticated;
drop policy if exists "sumar puntaje" on public.scores;

notify pgrst, 'reload schema';

-- Para volver atrás (si algo sale mal):
--   grant insert (name, score) on public.scores to anon;
--   create policy "sumar puntaje" on public.scores for insert to anon with check (true);
