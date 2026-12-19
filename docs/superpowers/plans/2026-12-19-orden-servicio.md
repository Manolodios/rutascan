# Orden de servicio y alta de cliente — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Crear la orden de servicio y la guía interna de alta de clientes de Rutiva, y alinear la landing para que diga «sin permanencia» en lugar de «sin contrato».

**Architecture:** Dos documentos Markdown en `docs/legal/` (plantilla cliente + checklist interno) y un cambio de copy en seis puntos de `rutiva-web/`. El build estático se regenera en `landing/` y se publica con el push a `main` (Render).

**Tech Stack:** Markdown, Next.js 16 (build estático), Node/npm, FastAPI (solo verificación de rutas).

**Spec:** Diseño corto aprobado en conversación el 2026-12-19: «términos + orden de servicio», pago con Binance/Pago Móvil/transferencia, sin permanencia.

## Global Constraints

- No tocar backend ni panel (`dashboard/`) en este bloque.
- No inventar RIF, domicilio, cuentas, wallets, tasas BCV ni datos fiscales: quedan como campos en blanco.
- No incluir secretos ni credenciales en los documentos.
- Español de Venezuela, lenguaje claro; el texto legal es borrador para revisión de un abogado.
- En Windows PowerShell usar `cmd /c "npm.cmd run ..."` (ExecutionPolicy bloquea `npm` directo).
- Commit en `main` y push; Render despliega automáticamente.
- Enlaces públicos: `https://rutascan.onrender.com/terminos.html` y `https://rutascan.onrender.com/privacidad.html`.

## Review Focus

- Que ningún dato fiscal o de pago quede inventado: todos los campos van en blanco.
- Que la aceptación por WhatsApp/correo quede como constancia, sin afirmar equivalencia legal absoluta.
- Que la landing no conserve ninguna aparición de «sin contrato» (seis puntos).
- Que la orden enlace términos y privacidad correctamente.
- Que el texto no prometa SLA ni disponibilidad que el plan gratuito de Render no garantiza.

---

### Task 1: Documentos legales

**Files:**
- Create: `docs/legal/orden-servicio.md`
- Create: `docs/legal/ALTA-CLIENTE.md`

**Interfaces:**
- Consumes: nada.
- Produces: plantilla `orden-servicio.md` y checklist `ALTA-CLIENTE.md`; no hay código que dependa de ellas.

- [ ] **Step 1: Crear `docs/legal/orden-servicio.md`**

Debe incluir, en este orden, con campos en blanco (`____` o `[ ]`):

1. Encabezado: «Orden de servicio Rutiva», número `RS-2026-____`, fecha.
2. Cliente: razón social, RIF, domicilio, representante legal (nombre, cédula, cargo), correo y teléfono.
3. Servicio: panel web + app Android + soporte por WhatsApp; camiones contratados; plan `$15/camión/mes`, mínimo `$30/mes`, `$12/camión` desde 10; total mensual.
4. Moneda y facturación: USD; si paga en bolívares, tasa BCV del día del pago; IVA incluido/no incluido/según factura.
5. Prueba: 30 días con fecha de inicio y fin; qué pasa al terminar.
6. Vigencia: mensual, sin permanencia; aviso de cancelación de 7 días antes del siguiente período.
7. Pago: mensual adelantado; Binance (USDT, red y wallet en blanco), Pago Móvil (banco, teléfono, cédula/RIF en blanco), transferencia (banco, cuenta, titular, RIF en blanco); comprobante por WhatsApp; atraso y suspensión.
8. Activación: fecha, llave de licencia y usuarios iniciales (en blanco).
9. Aceptación: responder «Acepto» por WhatsApp o correo; enlaces a términos y privacidad; constancia conservada como prueba; firmas de Rutiva y del cliente (nombre, cédula/RIF, fecha).
10. Pie: «Borrador para revisión legal» solo en una nota interna al final, no en el cuerpo que se envía al cliente.

- [ ] **Step 2: Crear `docs/legal/ALTA-CLIENTE.md`**

Debe incluir:

1. Checklist de 8 pasos: pedir datos y RIF; confirmar camiones y total; enviar orden + enlaces; recibir «Acepto» y comprobante; crear/renovar licencia en `#/plataforma`; entregar credenciales y agendar onboarding; anotar vencimiento y avisar 5 días antes; archivar en carpeta del cliente.
2. Mensaje de bienvenida por WhatsApp (texto listo para copiar, con placeholders).
3. Mensaje de aviso de renovación (texto listo para copiar, con placeholders).
4. Convención de carpeta: `clientes/<RIF>/` con orden, comprobante, RIF y notas (sin datos sensibles innecesarios).
5. Nota: la plantilla legal debe revisarla un abogado antes de usarla con clientes.

- [ ] **Step 3: Verificar contenido**

Run:
```powershell
Select-String -Path docs\legal\orden-servicio.md,docs\legal\ALTA-CLIENTE.md -Pattern 'RIF|Binance|Pago Móvil|transferencia|Acepto|sin permanencia|terminos.html|privacidad.html'
```
Expected: aparecen todos los términos obligatorios; no hay valores de RIF/cuenta/wallet inventados.

- [ ] **Step 4: Commit**

```powershell
git add docs/legal/orden-servicio.md docs/legal/ALTA-CLIENTE.md
git commit -m "docs: orden de servicio y guía de alta de clientes"
```

---

### Task 2: Landing «sin permanencia»

**Files:**
- Modify: `rutiva-web/src/app/layout.tsx:7`
- Modify: `rutiva-web/src/app/page.tsx:29`
- Modify: `rutiva-web/src/components/hero.tsx:49`
- Modify: `rutiva-web/src/components/pricing.tsx:51,163`
- Modify: `rutiva-web/src/lib/faq.ts:25`

**Interfaces:**
- Consumes: nada.
- Produces: copy de la landing sin la frase «sin contrato».

- [ ] **Step 1: Reemplazar las seis apariciones**

Cambios exactos:
- `layout.tsx`: `30 días de prueba, sin contrato.` → `30 días de prueba, sin permanencia.`
- `page.tsx`: `30 días de prueba, sin contrato.` → `30 días de prueba, sin permanencia.`
- `hero.tsx`: `<li>Sin contrato</li>` → `<li>Sin permanencia</li>`
- `pricing.tsx` línea 51: `30 días de prueba, sin contrato y pago por WhatsApp.` → `30 días de prueba, sin permanencia y pago por WhatsApp.`
- `pricing.tsx` línea 163: `30 días de prueba · Sin contrato · Pago por WhatsApp` → `30 días de prueba · Sin permanencia · Pago por WhatsApp`
- `faq.ts`: `Son 30 días de prueba, sin contrato,` → `Son 30 días de prueba, sin permanencia,`

- [ ] **Step 2: Verificar que no quede la frase vieja**

Run:
```powershell
Select-String -Path rutiva-web\src\**\*.tsx,rutiva-web\src\**\*.ts -Pattern 'sin contrato|Sin contrato'
```
Expected: sin resultados. Y:
```powershell
Select-String -Path rutiva-web\src\**\*.tsx,rutiva-web\src\**\*.ts -Pattern 'sin permanencia|Sin permanencia'
```
Expected: seis resultados.

- [ ] **Step 3: Commit**

```powershell
git add rutiva-web/src/app/layout.tsx rutiva-web/src/app/page.tsx rutiva-web/src/components/hero.tsx rutiva-web/src/components/pricing.tsx rutiva-web/src/lib/faq.ts
git commit -m "web: decir sin permanencia en la landing"
```

---

### Task 3: Build, publicación y verificación

**Files:**
- Modify: `landing/index.html` (regenerado por `copy:landing`)
- Modify: `landing/_next/**` (regenerado por `copy:landing`)

**Interfaces:**
- Consumes: los cambios de Task 2.
- Produces: build estático en `landing/` listo para Render.

- [ ] **Step 1: Lint y build**

Run desde `rutiva-web`:
```powershell
cmd /c "npm.cmd run lint"
cmd /c "npm.cmd run build"
```
Expected: ambos terminan sin errores.

- [ ] **Step 2: Copiar el build a `landing/`**

Run desde `rutiva-web`:
```powershell
cmd /c "npm.cmd run copy:landing"
```
Expected: `landing/index.html` actualizado.

- [ ] **Step 3: Verificar el HTML publicado**

Run:
```powershell
Select-String -Path landing\index.html -Pattern 'sin permanencia'
```
Expected: aparece. Y:
```powershell
Select-String -Path landing\index.html -Pattern 'sin contrato'
```
Expected: sin resultados.

- [ ] **Step 4: Verificar rutas del backend**

Run desde `backend`:
```powershell
..\.venv\Scripts\python.exe -m pytest tests/test_web_routes.py -q
```
Expected: todas pasan.

- [ ] **Step 5: Commit y push**

```powershell
git add landing rutiva-web
git commit -m "web: regenerar landing con sin permanencia"
git push origin main
```

- [ ] **Step 6: Verificar producción**

Esperar el despliegue de Render y ejecutar:
```powershell
curl.exe -sS https://rutascan.onrender.com/ | Select-String -Pattern 'sin permanencia'
curl.exe -sS -o NUL -w "%{http_code}" https://rutascan.onrender.com/app/
```
Expected: aparece «sin permanencia» y `/app/` responde `200`.

---

## Self-Review

- **Spec coverage:** los dos documentos cubren datos, plan, pago, prueba, vigencia, activación, aceptación y renovación; la landing cambia en los seis puntos detectados.
- **Step scan:** cada paso tiene una acción y una verificación; no hay pasos «TBD».
- **Type consistency:** no aplica (documentos y copy).
- **Review Focus:** cubierto con las verificaciones de contenido y de ausencia de «sin contrato».
- **Proportion:** plan corto; no transcribe los documentos completos, solo las secciones obligatorias.
