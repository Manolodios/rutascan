# RutaScan en la nube (gratis): Supabase + Render

Esta guía dejó RutaScan funcionando en un enlace fijo que **no depende de tu
PC**: ya está **completado y verificado**.

> ## ✅ <https://rutascan.onrender.com>
>
> | Prueba | Resultado |
> | --- | --- |
> | `/health` | `200` · `database: up` · `environment: production` |
> | Login ADMIN demo | `200` — Yasmín Bracho (ADMIN) |
> | Panel web y sitio | `200` en `/app/` (panel) y `/` (sitio), servidos desde la nube |
> | APK del celular | `200` — 24,7 MB descargables (arm64) |
> | Datos demo | 3 rutas del día · 4 camiones · 30 entregas asignadas (11 entregadas, 2 rechazos) · 36,7 % |
> | Licencia | `RUTA-4F7Q-2MX9-BN38` ACTIVA (la demo renueva su vencimiento al arrancar) |
> | Primer despliegue | 1 min 40 s |
>
> No hizo falta tarjeta: todo en plan gratuito (Render + Supabase).

---

## Parte 1 - Supabase (la base de datos) - YA ESTÁ LISTA

El proyecto `rutascan` existe en Supabase (ref `hkdustypbnkycrcctctg`) y el
asistente ya creó y verificó todo por usted con las migraciones:

| Migración | Qué hace |
| --- | --- |
| `rutascan_initial_schema` | Crea las 10 tablas (empresas, usuarios, camiones, rutas, escaneos…) |
| `rutascan_revoke_public_api_grants` | Cierra el acceso de la API pública de Supabase (`anon`/`authenticated`): solo entra la aplicación |
| `rutascan_add_fk_indexes` | Índices que recomendó el asesor de rendimiento |

El esquema exacto quedó guardado en `docs/supabase_schema.sql`. Los datos de
demostración se siembran solos al arrancar (en Render o en el PC). La tabla
`pod_files` (firmas y fotos de entrega) también la crea la aplicación al
arrancar con `create_all`, sin migración manual.

**Conexión: ya está hecha y probada ✅.** La aplicación no usa el usuario total
de la base: se creó un usuario dedicado `rutascan_app` con permisos justos
(leer y escribir tablas, nada más). La cadena de conexión completa está en
`CLAVES.txt`, sección 6 — es la misma que se pega en Render.

Se probó desde el PC el 17/10/2026: conexión OK, esquema verificado, datos de
demostración sembrados en la nube (empresa, usuarios, camiones, rutas y 258
escaneos) y login de administrador funcionando con esa base.

> Para consultar o administrar la base directamente:
> <https://supabase.com/dashboard/project/hkdustypbnkycrcctctg>

## Parte 2 - Render (el servidor) - YA ESTÁ LISTA

El servicio `rutascan` quedó creado en la cuenta de Render con esta
configuración (la misma que describe `render.yaml`):

| Ajuste | Valor |
| --- | --- |
| Repositorio | `Manolodios/rutascan` (privado), rama `main` |
| Runtime · plan · región | `python` · `free` · Virginia (misma región que Supabase) |
| Build | `pip install -r backend/requirements.txt` |
| Arranque | `cd backend && python -m scripts.init_db && uvicorn app.main:app --host 0.0.0.0 --port $PORT` |
| Healthcheck | `/health` |
| Auto-despliegue | activado: cada `push` a `main` reconstruye el sitio solo |
| URL | <https://rutascan.onrender.com> (sitio) · <https://rutascan.onrender.com/app/> (panel) |
| Panel del servicio | <https://dashboard.render.com/web/srv-dba060qjnfac73droohg> |

Variables cargadas: `PYTHON_VERSION=3.12.7`, `ENVIRONMENT=production`,
`SECRET_KEY` (aleatoria), `SEED_DEMO_DATA=true`, `DEMO_AUTO_REFRESH=true`,
`DEMO_READ_ONLY=true`, `WEB_DIR=../web`, `UPLOAD_DIR=../uploads`, más `PLATFORM_API_KEY` y
`DATABASE_URL` (los dos secretos viven en `CLAVES.txt`, secciones 6 y 7 — nunca
en el repositorio).

> 🔄 **La demo nunca se ve vacía.** Con `DEMO_AUTO_REFRESH=true`, cada arranque
> y cada medianoche local (`America/Caracas`) corre las fechas del tenant de
> demostración hasta **hoy** (rutas de hoy,
> escaneos "hace un momento", licencia vigente) sin tocar ids, cantidades ni los
> QR ya impresos. Solo actúa sobre la empresa demo (licencia
> `RUTA-4F7Q-2MX9-BN38`); los datos de un cliente real jamás se modifican.
> Para hacerlo a mano contra cualquier base:
> `cd backend && python -m scripts.refrescar_demo` (con `DATABASE_URL` en el
> entorno).

> ⚠️ Requisito que costó un paso extra: además de autorizar la aplicación de
> GitHub, Render exige una **credencial de Git** en
> *Account settings → Account Security → **Git Deployment Credentials** →
> Add credential → GitHub*, autorizando el repositorio. Sin ella la API responde
> `passed in repository URL is invalid or unfetchable`.

## Parte 3 - Comprobar (ya comprobado ✅)

1. Abra <https://rutascan.onrender.com>: aparece la página comercial.
2. Entre al panel con **Entrar al panel** (<https://rutascan.onrender.com/app/>) o
   con **Probar la demo**, y use las credenciales de demostración (ver
   `CLAVES.txt` o el botón "Ver credenciales de demostración" en el login).
3. Verifique Panel / Productos / Seguridad / Licencia y el menú **Plataforma**
   (`#/plataforma`) con la clave de plataforma.

Comprobaciones realizadas el 17/10/2026 y reverificadas el 18/11/2026
**desde fuera de la red del PC**:

| Endpoint | Resultado |
| --- | --- |
| `GET /health` | `200` · `{"status":"ok","database":"up","environment":"production"}` (también responde a `HEAD`) |
| `POST /auth/login` (ADMIN) | `200` — token válido (Yasmín Bracho) |
| `GET /` (sitio) · `GET /app/` (panel) | `200` — landing y HTML + `assets/*.js` + `*.css` |
| `HEAD /uploads/RutaScan-Celular.apk` | `200` — 24,7 MB (arm64) |
| `GET /api/v1/admin/dashboard/summary` | `200` — 3 rutas del día, 4 camiones, 30 entregas asignadas (11 entregadas, 2 rechazos), 36,7 % |
| `GET /api/v1/admin/license` | `200` — `RUTA-4F7Q-2MX9-BN38`, ACTIVA (vencimiento renovado por la demo) |

**Pruebas automatizadas:** 79 en verde (30/11/2026), incluidas las de
revocación durable de tokens.

## Parte 4 - El celular

El APK se descarga directo de la nube. Hay dos versiones, según el teléfono
(se compilan con `--split-per-abi`: mucho más livianas que el APK universal de
64 MB, que tarda más en descargar e instalar):

| Teléfono | Enlace | Tamaño |
| --- | --- | --- |
| Normal (arm64, casi todos) | <https://rutascan.onrender.com/uploads/RutaScan-Celular.apk> | 23 MB |
| Antiguo / 32 bits | <https://rutascan.onrender.com/uploads/RutaScan-Celular-32bits.apk> | 19 MB |

Compilación (desde `mobile/`, dejando la nube como servidor por defecto):

```powershell
flutter build apk --release --split-per-abi `
  --dart-define=API_BASE_URL=https://rutascan.onrender.com
```

Luego se copian con el nombre público que usa el panel:

```powershell
Copy-Item build/app/outputs/flutter-apk/app-arm64-v8a-release.apk   ..\uploads\RutaScan-Celular.apk -Force
Copy-Item build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk ..\uploads\RutaScan-Celular-32bits.apk -Force
```

> La app exige **Android 7 (API 24) o superior**. Si el teléfono es más antiguo,
> el instalador no puede completar la instalación.

En la app instalada:

1. En la pantalla de inicio de sesión toque **Servidor**.
2. Escriba `https://rutascan.onrender.com` y guarde (o **Ajustes → Cambiar
   dirección**).
3. Inicie sesión con un usuario DRIVER (`20148379` / `3456`).

> **Probado en emulador (30/11/2026):** Android 33 x86_64, login de admin y
> conductor, ruta, escaneo manual, firma y cola offline. La cámara virtual del
> emulador no abre (`genericError`); en el teléfono real use la cámara. El APK
> arm64 firmado sigue pendiente de probar en un teléfono físico.
>
> **La demo pública es de solo lectura en producción.** Para probar escrituras
> (entregas, evidencias), cree una empresa de prueba con
> `POST /api/v1/platform/companies` y use su licencia; no use la licencia demo.

> Los APK viajan al servidor **dentro del repositorio** (`uploads/` en la raíz
> del proyecto). En Render la variable `UPLOAD_DIR=../uploads` apunta a esa
> carpeta (el proceso corre desde `backend/`). Como `uploads/` está excluida en
> `.gitignore`, una versión nueva se publica con
> `git add -f uploads/RutaScan-Celular.apk uploads/RutaScan-Celular-32bits.apk`
> + commit + push.

---

## Cosas que debe saber del plan gratuito

- **Render duerme el servicio** tras 15 minutos sin visitas, y el primer
  acceso después de eso tarda ~40-60 segundos (se ve "Application loading";
  medido el 25-10-2026: **42,5 s**). Para que no pase hay **keep-alive en
  tres capas**, y la principal vive en internet:
  1. **UptimeRobot** (gratis, sin tarjeta): monitor cada 5 min sobre
     `https://rutascan.onrender.com/` (la portada, lo que ve el visitante).
     Cubre las 24 h del día **aunque su PC esté apagada**. Es la capa
     principal; alta paso a paso en la sección siguiente.
  2. **Su PC**: `MANTENER DESPIERTO.bat` deja una tarea de Windows que toca la
     web cada 13 min mientras su sesión esté abierta. Medido: 40/40 pings OK,
     cada 13 min exactos. Registro en
     `%LOCALAPPDATA%\RutaScan\tools\mantener-despierto.log`.
  3. **GitHub Actions** (`.github/workflows/keep-alive.yml`): toca `/health` y
     la portada cada 13 min desde los servidores de GitHub. Medido el 25-26
     oct 2026: de ~90 marcas del reloj solo ejecutó **4** (cada 2-6 h; GitHub
     descarta casi todas bajo carga). **No sirve como capa única**: se queda
     como extra y como aviso por correo si el servicio se cae.
  - Lo que **no** alcanza: PC apagada + solo GitHub (2-6 h entre ping y 15 min
    para dormir). Sin UptimeRobot, de madrugada el primer visitante espera
    ~40 s.


- **Supabase pausa** proyectos gratuitos tras ~7 días sin uso. Si pasa, entre a
  supabase.com y pulse **Restore**; no se pierden datos.
- **Respaldos: implementados y probados (30/11/2026).** El plan gratuito de
  Supabase no incluye copias automáticas. En este PC quedó:
  1. `tools/respaldo_rutascan.ps1`: `pg_dump` 17.7 contra el *session pooler*
     (puerto 5432), comprime y cifra con 7z (`-mhe=on`), verifica el archivo,
     guarda el SHA-256 y aplica retención de 8 copias. La contraseña del
     respaldo se lee de `CLAVES.txt` (`RESPALDO_BD_PASSWORD`); sin ese archivo
     no se puede crear ni restaurar.
  2. Tarea de Windows **RutaScan - Respaldo semanal**, domingos 20:00. Se
     ejecutó manualmente con resultado 0; el registro está en
     `Documents\RutaScan-Backups\respaldo.log`.
  3. Restauración probada: se descifró el `.7z`, se restauró en PostgreSQL 17.7
     local y coincidieron las 12 tablas (258 entregas, 159 líneas, 25 rutas,
     6 usuarios). Para repetirla:
     `7zr x -p<clave> rutascan-AAAAMMDD.7z -o<destino>`, luego
     `pg_restore --no-owner --no-privileges -d <base_de_prueba> <archivo>.dump`.
  4. El script copia automáticamente el `.7z` y su SHA-256 a
     `OneDrive\RutaScan-Backups` (misma retención de 8) cuando OneDrive está
     configurado. Los originales quedan en `Documents\RutaScan-Backups`.
  **Supabase Pro** (~25 USD/mes) sigue siendo la opción más simple si prefiere
  copias diarias administradas. El repositorio es público: **nunca**
  suba respaldos, `CLAVES.txt`, keystores ni variables de entorno. Si quiere el
  código privado, cambie la visibilidad del repositorio en GitHub; Render sigue
  desplegando igual.
- **Si Supabase bloquea conexiones nuevas** (error `ECIRCUITBREAKER` en los
  registros de Render, normalmente tras cambiar la contraseña de la base), la
  API ya no se cae: arranca en modo degradado (`/health` responde
  `database: down`), deja de reintentar en bucle y se recupera sola cuando el
  bloqueo temporal expira (unos minutos). No hace falta reiniciar Render; si
  pasados 10 minutos sigue igual, revise `DATABASE_URL` en Render.
- **La base está blindada**: las tablas no son accesibles por la API pública de
  Supabase (se revocaron los permisos de `anon`/`authenticated`); solo entra la
  aplicación con su cadena de conexión, que vive únicamente en Render (variable
  segura) y en `CLAVES.txt` en su PC. Los asesores de seguridad de Supabase no
  reportan hallazgos.
- Las **fotos y firmas de evidencia** se guardan en la base de datos (tabla
  `pod_files`), comprimidas (foto JPEG de máx. 1600 px, firma PNG de máx. 1000
  px): sobreviven a reinicios y despliegues de Render. El APK también queda,
  porque viene del repositorio. Los datos (empresa, usuarios, escaneos) viven
  en Supabase y no se pierden.
- **Redis (Render Key Value)**: `rutascan-cache` en virginia, plan free,
  `noeviction`. El plan free **no persiste**, así que la revocación de tokens
  tiene su fuente de verdad en Postgres (`revoked_tokens`) y Redis solo acelera.
  Probado en producción el 30/11/2026: tras vaciar Redis, un access token y su
  refresh token revocados siguen dando `401`. `/health` reporta
  `cache_backend`.
- No hay claves en el repositorio: `SECRET_KEY` la genera Render y los dos
  secretos se cargan como variables de entorno.

### Dar de alta UptimeRobot (una sola vez, ~5 minutos)

No pide tarjeta ni datos de la empresa. Es un vigilante externo que visita su
página cada 5 minutos; como siempre hay visita, Render no llega a dormir.

1. Entre en <https://uptimerobot.com> y pulse **Sign Up** (arriba a la derecha).
2. Escriba su correo y una contraseña. No pide tarjeta.
3. Abra el correo de confirmación que le llega (revise *spam* / *correo no
   deseado*) y pulse el enlace.
4. Ya dentro, pulse **+ Add New Monitor** (botón verde/naranja).
5. Llene **solo** esto:

   | Campo | Valor |
   | --- | --- |
   | Monitor Type | **HTTP(s)** |
   | Friendly Name | `RutaScan` |
   | URL (or IP) | `https://rutascan.onrender.com/` |
   | Monitoring Interval | **5 minutes** |

6. Pulse **Create Monitor**. En unos segundos queda con el punto verde **Up**.
7. Avise para verificar: se comprueba el efecto y queda aquí el resultado.

Opcional y gratis: puede añadir un **segundo** monitor con la URL
`https://rutascan.onrender.com/health` (vigila también la base de datos). El
plan gratuito admite 50 monitores con 5 minutos de intervalo. UptimeRobot
además le avisa por correo si la web alguna vez se cae de verdad.

---

## Actualizar la nube

- **Cualquier cambio** (backend, panel ya compilado en `web/`, APK):
  `git push` a `main` → Render reconstruye solo (**~2 minutos**, medido).
- **Panel web**: en el PC, `cd dashboard && npm run build:web` (copia el build a
  `web/`), luego `git add web && git commit -m "panel" && git push`.
- **A mano desde el panel**: <https://dashboard.render.com/web/srv-dba060qjnfac73droohg>
  → **Manual Deploy → Deploy latest commit** (o **Clear build cache & deploy**
  si algo quedara raro).
- **Ver los registros** (para diagnosticar): mismo panel del servicio →
  pestaña **Logs**.

## Referencia rápida

| Dato | Valor |
| --- | --- |
| URL pública | <https://rutascan.onrender.com> |
| APK del celular | <https://rutascan.onrender.com/uploads/RutaScan-Celular.apk> |
| Base de datos | Supabase `hkdustypbnkycrcctctg` (usuario dedicado `rutascan_app`) |
| Esquema | `docs/supabase_schema.sql` (migraciones `rutascan_*`) |
| Servicio Render | `rutascan` · `srv-dba060qjnfac73droohg` · python · free · Virginia |
| Panel del servicio | <https://dashboard.render.com/web/srv-dba060qjnfac73droohg> |
| Env obligatorias | `DATABASE_URL` y `PLATFORM_API_KEY` (ver `CLAVES.txt`, secciones 6-7) |
| Env automáticas | `SECRET_KEY` (generada), `SEED_DEMO_DATA=true`, `DEMO_AUTO_REFRESH=true`, `DEMO_READ_ONLY=true`, `WEB_DIR=../web`, `UPLOAD_DIR=../uploads` |
| Python | 3.12.7 (`PYTHON_VERSION`) |
| Arranque | `cd backend && python -m scripts.init_db && uvicorn app.main:app --host 0.0.0.0 --port $PORT` |
| Healthcheck | `/health` |
| Keep-alive (que no duerma) | Principal: UptimeRobot cada 5 min (24/7, PC apagada) · respaldo: PC `MANTENER DESPIERTO.bat` · extra débil: GitHub Actions |
