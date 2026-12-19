# Alta de cliente Rutiva — guía interna

> Uso interno. No enviar este documento al cliente.
> La plantilla `orden-servicio.md` debe revisarla un abogado antes de usarse con clientes.

## Antes de empezar

- Ten a mano: nombre o razón social, RIF, domicilio, representante legal, cédula, correo y teléfono.
- Define camiones y plan: $15/camión/mes, mínimo $30/mes; desde 10 camiones, $12/camión/mes.
- Define con tu contador si el precio lleva IVA y cómo vas a facturar.
- Ten listos los datos de cobro: Binance, Pago Móvil y transferencia.

## Checklist de alta

1. Pedir al cliente los datos y el RIF.
2. Confirmar camiones, total mensual y fecha de inicio de la prueba.
3. Enviar la orden de servicio y los enlaces de términos y privacidad.
4. Recibir «Acepto» por WhatsApp o correo y el comprobante de pago. Guardar captura o PDF.
5. Crear o renovar la empresa en `#/plataforma`: licencia, camiones, vencimiento y usuario administrador.
6. Entregar credenciales y agendar el onboarding: productos, camiones, usuarios y primera ruta.
7. Anotar el vencimiento y avisar 5 días antes.
8. Archivar en `clientes/<RIF>/`: orden, comprobante, RIF y notas. No guardar PIN ni claves.

## Mensaje de bienvenida (WhatsApp)

```text
¡Hola, [nombre]! Bienvenido a Rutiva. Para dejar tu cuenta lista necesito: razón social, RIF, domicilio, nombre y cédula del representante, correo y teléfono. Con eso te envío la orden de servicio y los datos de pago. La prueba es de 30 días, sin permanencia.
```

## Mensaje de renovación (WhatsApp)

```text
Hola, [nombre]. Tu licencia de Rutiva vence el [fecha]. Para renovar el mes, el total es $[monto] por [N] camiones. Puedes pagar por Binance, Pago Móvil o transferencia. Te envío los datos y, al confirmar, renuevo la licencia el mismo día.
```

## Convención de carpetas

```text
clientes/<RIF>/
  orden-servicio-<fecha>.pdf
  comprobante-<fecha>.pdf
  rif.pdf
  notas.md
```

## Recordatorios

- Prueba: avisar el día 25 de los 30.
- Renovación: avisar 5 días antes del vencimiento.
- Si no paga: aplicar los días de gracia de la orden, suspender y avisar por WhatsApp.
