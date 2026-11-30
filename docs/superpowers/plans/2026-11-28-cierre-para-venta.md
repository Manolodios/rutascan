# Cierre para la primera venta — 28/11/2026

## Objetivo

Dejar RutaScan en condiciones de vender la primera licencia: producción estable,
credenciales rotadas, respaldo probado, APK verificado y operación documentada.
Cada tarea termina con evidencia verificable, no con una suposición.

## Reglas

- No imprimir ni versionar secretos. `CLAVES.txt`, `.env`, keystore y respaldos
  viven fuera de Git.
- No romper producción: todo cambio se prueba localmente y se verifica en Render
  después del deploy.
- Lo que dependa de una cuenta personal (GitHub, Upstash, UptimeRobot, teléfono
  físico) se documenta como acción del usuario, con pasos exactos.
- Trabajar sobre `main`; Render despliega automáticamente.

## Tareas

### 1. Redis: dejar de usar la credencial expuesta

**Problema:** la contraseña de Upstash quedó en logs viejos y en la conversación.

**Ruta:** crear un Key Value de Render en la misma región (`virginia`), actualizar
`REDIS_URL` en el servicio y verificar en los logs que el arranque usa el nuevo
host. La base de Upstash queda sin uso; el usuario debe borrarla al confirmar.

**Aceptación:** `/health` sigue `ok`, login funciona, logs muestran el host nuevo
y ningún error de caché. La URL vieja ya no aparece en la configuración.

**Estado:** completado (30/11/2026). Render Key Value `rutascan-cache`
(virginia, free, `noeviction`); los logs confirman
`Cache: connected to Redis at redis://red-…:6379`. Como el plan free no
persiste, la revocación de tokens quedó durable en Postgres (`revoked_tokens`):
se probó en producción vaciando Redis y el access/refresh token revocados
siguen dando `401`. 79 pruebas en verde.

### 2. Respaldo real y restauración probada

**Problema:** el plan gratuito de Supabase no incluye copias automáticas.

**Ruta:** instalar PostgreSQL portable fuera del repositorio, ejecutar `pg_dump`
contra Supabase con la cadena correcta (`postgresql://`, puerto 5432), restaurar
en una base local aparte y comparar conteos. Programar un respaldo semanal en
Windows con retención y guardar los archivos fuera del repositorio.

**Aceptación:** dump creado, restauración local exitosa, conteos de tablas
principales iguales, tarea programada activa y documento con el procedimiento.

**Estado:** completado (30/11/2026). `pg_dump` 17.7 → archivo de 71.946 bytes;
restauración en PostgreSQL 17.7 local con 12/12 tablas y conteos idénticos
(258 entregas, 159 líneas, 25 rutas, 6 usuarios). Respaldo semanal cifrado con
`tools/respaldo_rutascan.ps1`, tarea de Windows domingos 20:00, retención 8,
descifrado y restauración verificados.

### 3. APK: prueba funcional en emulador y límite del dispositivo real

**Problema:** el APK firmado nunca se instaló en un teléfono.

**Ruta:** compilar la app para x86_64, instalar en el emulador Android 33, iniciar
sesión como admin y conductor, recorrer una ruta, registrar escaneo/evidencia y
probar el modo sin conexión. El APK firmado arm64 se reserva para el teléfono
físico del usuario.

**Aceptación:** app abre sin crashes, login OK, flujo principal completo y
evidencia visible. Documentar lo que solo se puede probar en un teléfono real.

**Estado:** completado en emulador (30/11/2026). Android 33 x86_64: login
admin y conductor, ruta, escaneo manual, firma PNG, entrega 2/2, ruta
`COMPLETED`; cola offline 1 → sincronización → 0 y ruta `COMPLETED`. La
evidencia quedó visible en el panel (botón de prueba de entrega). La cámara
virtual del emulador no abre (`genericError`), por eso se usó "Código manual";
falta probar cámara y APK arm64 en un teléfono real.

### 4. Llave del APK respaldada

**Problema:** si se pierde el keystore, no se pueden publicar actualizaciones.

**Ruta:** crear un archivo cifrado con la llave y `key.properties`, guardarlo
fuera del repositorio (y en OneDrive si existe), y anotar la contraseña en
`CLAVES.txt`. Verificar que el archivo se puede abrir y que la huella coincide.

**Aceptación:** copia cifrada verificada + instrucciones para el usuario.

**Estado:** completado (30/11/2026). `rutascan-keystore-20261130.7z`
(3.007 bytes, SHA-256 `8B6DCD44…`) en `Documents\RutaScan-Backups` y
`OneDrive\RutaScan-Backups`; contraseña en `CLAVES.txt`; prueba 7z OK; huella
del keystore = huella del APK (`EC:AB:D7:…:91:A7`).

### 5. Keep-alive y monitoreo

**Problema:** GitHub Actions ejecuta pocas veces; UptimeRobot requiere cuenta.

**Ruta:** mantener la tarea de Windows activa, documentar UptimeRobot como la
solución 24/7 y dejar el parche del workflow listo. Si Render permite un cron
gratuito, evaluarlo; si no, no inventar infraestructura.

**Aceptación:** estado actual documentado, tarea de Windows verificada y pasos
exactos para UptimeRobot.

**Estado:** parcial. La tarea de Windows está activa; UptimeRobot está
documentado pero requiere la cuenta del usuario; el parche del workflow está
listo en `Documents\RutaScan-Backups\keep-alive.patch`, bloqueado porque el
PAT no tiene scope `workflow`.

### 6. Acciones que solo puede hacer el usuario

- Revocar el PAT `ghp_tbWl…` en GitHub.
- Borrar la base de Upstash cuando el nuevo Redis esté verificado.
- Decidir la visibilidad del repositorio (público AGPL o privado).
- Probar el APK firmado en un teléfono real.
- Crear la cuenta de UptimeRobot (si se quiere monitoreo 24/7).

## Orden de ejecución

1. Redis nuevo y verificación.
2. Respaldo y restauración.
3. Emulador y prueba funcional.
4. Respaldo del keystore.
5. Documentación, commit y smoke test final.
