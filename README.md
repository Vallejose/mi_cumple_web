# Level 32

Invitación a la fiesta del Level 32 (viernes 18/12/2026). Una sola página: `index.html`.

## Completar los datos

Todo lo pendiente está en el bloque **DATOS DE LA FIESTA** al principio del `<script>` en `index.html`: nombre, WhatsApp, hora, lugar, link de Maps y playlist de Spotify.

## TOP 10 compartido (Supabase)

1. Creá un proyecto gratis en https://supabase.com.
2. En **SQL Editor**, pegá y corré `supabase/setup.sql`.
3. En **Project Settings > API** copiá la *Project URL* y la clave pública *anon* (o *publishable*) y ponelas en `sbUrl` y `sbKey`.

Esa clave es pública por diseño: solo deja ver el ranking y sumar puntajes. Sin estos datos el ranking queda guardado solo en cada celular.

## Confirmaciones por Telegram

"Jugador listo" y "Game over" guardan el nombre en la tabla `confirmaciones` y te llega un mensaje por Telegram. Si algo falla, la página ofrece mandarlo por WhatsApp.

1. En Telegram hablale a **@BotFather**, mandá `/newbot` y seguí los pasos. Te da un **token** (secreto: no lo compartas).
2. Mandale cualquier mensaje a tu bot nuevo.
3. Abrí en el navegador `https://api.telegram.org/bot<TOKEN>/getUpdates` (con tu token). Buscá `"chat":{"id":` y copiá ese número: es tu **chat_id**.
4. En Supabase, en **Vault**, creá dos secretos: `telegram_token` con el token y `telegram_chat_id` con el número.
5. En **SQL Editor**, pegá y corré `supabase/confirmaciones.sql`.

## Seguridad (orden para aplicar)

Los archivos están en `supabase/seguridad/`. Se corren en Supabase > SQL Editor.

1. `1-mirar-y-limpiar.sql`: ver y borrar puntajes/confirmaciones truchas.
2. `2-blindar.sql`: permisos mínimos, reglas de nombres y puntajes, frenos de velocidad y la "ficha de partida". Funciona con la página vieja y con la nueva.
3. Pasar a `main` la página nueva (pide ficha al jugar y la devuelve al guardar).
4. `3-cerrar-puerta-vieja.sql`: después del paso 3, saca el permiso de insertar puntajes directo. Ahí el truco del POST a `/rest/v1/scores` deja de funcionar.

`revisar.sql` muestra qué puede hacer cada rol (no cambia nada).

La clave `sb_publishable_...` es pública por diseño: lo que protege la base son los permisos y las reglas, no esconder la clave.
