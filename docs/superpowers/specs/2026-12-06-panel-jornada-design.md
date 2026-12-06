# Panel principal: más datos de la jornada (5 piezas) — diseño

Fecha: 2026-12-06
Estado: aprobado por el usuario ("haz los 5, empieza 1 por 1")

## Intención
Que el administrador vea en el panel de operación los datos de la jornada del
día de un vistazo, sin sobrecargar: rutas, conductores activos, ritmo por hora,
y los avisos importantes (licencia por vencer, devoluciones pendientes).

## No-objetivos / anti-goals
- No añadir mapas por conductor, ni GPS continuo, ni notificaciones push, ni
  tablas largas en el panel principal (van en secciones dedicadas).
- No cambiar el backend de forma invasiva: todo lo que se muestra ya existe en
  `/api/v1/admin/dashboard/summary`, `/live-map` y `/license`. Solo se añade un
  campo nuevo (conductores activos) si hace falta.

## Decisiones (cómo se construye)
- **Todas las piezas son componentes React nuevos** en `dashboard/src/components/`
  que consumen los datos que ya provee `useDashboardData` (summary, liveMap,
  license), salvo la pieza 2 que añade un campo al summary del backend.
- Se respeta el patrón existente: `DashboardCard` + `CardHeader/CardTitle/
  CardDescription` + contenido compacto. Diseño oscuro, rojo de marca, tipografía
  Geist, `tabular-nums`, texto `xs`/`sm`.
- Las 5 piezas se montan en la cuadrícula de `rs-dashboard.tsx` sin romper el
  orden visual actual (KPIs, gráfica semanal, camiones, actividad, licencia).
- Textos en español venezolano ("devoluciones", "camiones en ruta", "vence el…").

## Las 5 piezas (orden de construcción)
1. **Estado de rutas del día** — tarjeta compacta con `total · en ruta ·
   completadas · planificadas` en colores (verde=completadas, rojo=en ruta,
   gris=planificadas). Datos: `summary.routes`.
2. **Conductores activos hoy** — "De N conductores, M han escaneado hoy" con mini
   avance. Añade al summary del backend: `drivers.total` y `drivers.active_today`
   (distinct driver_id en DeliveryLog de hoy).
3. **Entregas por hora de hoy** — mini-gráfica de barras (entregas vs rechazos
   por hora, 6-22 h). Backend: contar DeliveryLog por hora local de hoy (2 series).
4. **Próximo vencimiento (banner)** — banner ámbar "Su licencia vence en X días"
   con botón "Ver licencia" → `#/licencia`. Datos: `license` del provider. Solo
   ADMIN. Avisa también si ya venció/suspendida.
5. **Devoluciones clic → ruta** — el banner existente de devoluciones pendientes
   se convierte en enlace a la ruta correspondiente (primera ruta del día con
   rechazos). Datos: `summary.deliveries.returns_pending` + `liveMap.trucks`.

## Alcance de cada pieza
- Pieza 1 y 3: solo frontend (datos ya existen).
- Pieza 2: pequeño cambio en `backend/app/services/dashboard.py` +
  `dashboard/src/lib/api.ts` + componente.
- Pieza 4: solo frontend, reutiliza `license` y enlaza a `#/licencia`.
- Pieza 5: solo frontend, convierte banner en `Link` a `#/rutas?...`.

## Riesgos / notas
- El summary se consulta cada 30 s (polling existente): las piezas 1-3 se
  actualizan solas.
- No romper el contrato del summary: añadir campos es aditivo, el frontend los
  lee opcionalmente (`?? 0`).
- Mantener accesibilidad: `aria-hidden` en íconos decorativos, texto claro.
