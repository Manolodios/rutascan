/* eslint-disable @next/next/no-img-element */

import type { CSSProperties } from "react";
import { Check, TriangleAlert, WifiOff } from "lucide-react";

const sheetStyle = (index: number) =>
  ({ "--sheet-index": index }) as CSSProperties;

const PHONE_ROWS = [
  { client: "Bodega La Rosa", detail: "Harina P.A.N. ×12", saved: true },
  { client: "Abasto El Carmen", detail: "Aceite Vatel ×8", saved: true },
  { client: "Mini abasto San José", detail: "Arroz Primor ×6", saved: false },
];

const ALERTS = [
  { label: "Reloj adelantado", count: "1" },
  { label: "Fuera del manifiesto", count: "1" },
  { label: "Bloqueo de PIN", count: "4" },
  { label: "GPS simulado", count: "1" },
];

export function Features() {
  return (
    <section id="funciones" aria-labelledby="features-title" className="bg-brand text-white">
      <div className="shell pb-12 pt-20 md:pb-16 md:pt-28">
        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-white">
          03 · Funciones
        </p>
        <h2
          id="features-title"
          className="mt-4 max-w-[13ch] text-[clamp(2.75rem,6.5vw,6rem)] font-semibold leading-[0.92] tracking-[-0.035em] text-white"
        >
          Lo que no se te puede escapar
        </h2>
      </div>

      <div className="px-3 sm:px-5 md:px-6">
        {/* 01 · Sin señal */}
        <article
          className="feature-sheet bg-sea text-white"
          style={sheetStyle(0)}
        >
          <div className="shell flex flex-col pb-10 pt-4 md:min-h-[78svh] md:pb-14 md:pt-5">
            <div className="flex items-baseline gap-4">
              <span className="text-sm font-semibold tabular-nums">01</span>
              <h3 className="text-[clamp(1.4rem,2.2vw,2rem)] font-semibold leading-tight tracking-[-0.02em]">
                Funciona sin señal
              </h3>
            </div>

            <div className="mt-6 grid flex-1 items-center gap-8 md:mt-8 md:grid-cols-12 md:gap-10">
              <div className="order-2 md:order-1 md:col-span-5">
                <p className="max-w-[40ch] text-[17px] leading-relaxed text-white md:text-lg">
                  La app del conductor guarda cada escaneo en el teléfono aunque no haya internet. Cuando vuelve la señal, sube todo solo y conserva la hora y la ubicación originales.
                </p>
                <ul className="mt-6 space-y-3 text-[15px] md:text-base">
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Escanea sin internet; el registro queda en el teléfono.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>La oficina ve lo pendiente de sincronizar sin llamar al chofer.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>La sincronización se reintenta sola cuando vuelve la cobertura.</span>
                  </li>
                </ul>
              </div>

              <div className="order-1 md:order-2 md:col-span-7">
                <div
                  role="img"
                  aria-label="Pantalla del teléfono con la ruta P84LS6V: dos entregas guardadas sin señal y una visita pendiente."
                  className="mx-auto w-full max-w-[360px] rounded-[38px] bg-ink p-2.5 shadow-[0_30px_60px_-30px_rgba(0,0,0,0.55)]"
                >
                  <div className="overflow-hidden rounded-[30px] bg-paper text-ink">
                    <div className="flex items-center justify-between gap-3 border-b border-ink/10 px-5 py-4">
                      <div>
                        <p className="text-[11px] font-semibold uppercase tracking-[0.12em] text-muted">
                          Rutiva · App del conductor
                        </p>
                        <p className="mt-0.5 text-sm font-semibold">Ruta P84LS6V</p>
                      </div>
                      <span className="shrink-0 rounded-full bg-ink px-2.5 py-1 text-[11px] font-semibold text-bone">
                        Sin señal
                      </span>
                    </div>

                    <div className="mx-4 mt-4 flex items-center gap-2 rounded-xl bg-mustard px-3 py-2 text-[13px] font-semibold text-ink">
                      <WifiOff className="h-4 w-4 shrink-0" aria-hidden="true" />
                      2 registros esperando señal
                    </div>

                    <ul className="space-y-2.5 p-4">
                      {PHONE_ROWS.map((row) => (
                        <li
                          key={row.client}
                          className="flex items-center justify-between gap-3 rounded-xl border border-ink/10 bg-white px-3.5 py-3"
                        >
                          <div className="min-w-0">
                            <p className="truncate text-sm font-semibold">{row.client}</p>
                            <p className="text-xs text-muted">{row.detail}</p>
                          </div>
                          <span
                            className={
                              row.saved
                                ? "shrink-0 rounded-full bg-sea px-2.5 py-1 text-[11px] font-semibold text-white"
                                : "shrink-0 rounded-full border border-ink/25 px-2.5 py-1 text-[11px] font-medium text-muted"
                            }
                          >
                            {row.saved ? "Guardado" : "Por visitar"}
                          </span>
                        </li>
                      ))}
                    </ul>

                    <p className="border-t border-ink/10 px-5 py-3 text-xs text-muted">
                      Al volver la señal se sincroniza solo, sin perder la hora original.
                    </p>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </article>

        {/* 02 · Prueba de cada entrega */}
        <article
          className="feature-sheet bg-mustard text-ink"
          style={sheetStyle(1)}
        >
          <div className="shell flex flex-col pb-10 pt-4 md:min-h-[78svh] md:pb-14 md:pt-5">
            <div className="flex items-baseline gap-4">
              <span className="text-sm font-semibold tabular-nums">02</span>
              <h3 className="text-[clamp(1.4rem,2.2vw,2rem)] font-semibold leading-tight tracking-[-0.02em]">
                Prueba de cada entrega
              </h3>
            </div>

            <div className="mt-6 grid flex-1 items-center gap-8 md:mt-8 md:grid-cols-12 md:gap-10">
              <div className="order-2 md:order-1 md:col-span-5">
                <p className="max-w-[40ch] text-[17px] leading-relaxed text-ink md:text-lg">
                  Producto, cantidad, hora, ubicación y firma. Cada entrega queda documentada y se puede revisar después, sin depender de la memoria del chofer ni de una foto suelta.
                </p>
                <ul className="mt-6 space-y-3 text-[15px] md:text-base">
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Firma y evidencia en cada entrega.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Rechazos con motivo y devoluciones pendientes.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Historial con hora y ubicación para revisar después.</span>
                  </li>
                </ul>
              </div>

              <div className="order-1 md:order-2 md:col-span-7">
                <div
                  role="img"
                  aria-label="Comprobante de entrega de Bodega La Rosa con Harina P.A.N., Aceite Vatel, hora, ubicación y firma."
                  className="mx-auto w-full max-w-[520px] rounded-[22px] bg-paper p-5 text-ink shadow-[0_24px_50px_-32px_rgba(42,17,16,0.55)] md:p-6"
                >
                  <div className="flex items-start justify-between gap-4 border-b border-ink/10 pb-4">
                    <div>
                      <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                        Prueba de entrega
                      </p>
                      <p className="mt-1 text-lg font-semibold">Bodega La Rosa</p>
                      <p className="text-sm text-muted">Cabimas, Zulia · Ruta 01</p>
                    </div>
                    <span className="inline-flex shrink-0 items-center gap-1.5 rounded-full bg-sea px-3 py-1.5 text-xs font-semibold text-white">
                      <Check className="h-3.5 w-3.5" aria-hidden="true" />
                      Entregada
                    </span>
                  </div>

                  <ul className="divide-y divide-ink/10 text-[15px]">
                    <li className="flex justify-between gap-3 py-2.5">
                      <span>Harina P.A.N. 1 kg</span>
                      <span className="font-semibold tabular-nums">×12</span>
                    </li>
                    <li className="flex justify-between gap-3 py-2.5">
                      <span>Aceite Vatel 1 L</span>
                      <span className="font-semibold tabular-nums">×8</span>
                    </li>
                  </ul>

                  <dl className="mt-2 grid grid-cols-2 gap-3 text-sm">
                    <div>
                      <dt className="text-muted">Hora</dt>
                      <dd className="font-medium">10:42 a. m.</dd>
                    </div>
                    <div>
                      <dt className="text-muted">Recibió</dt>
                      <dd className="font-medium">María G.</dd>
                    </div>
                  </dl>

                  <div className="mt-4 border-t border-ink/10 pt-3">
                    <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                      Firma de recibido
                    </p>
                    <svg
                      aria-hidden="true"
                      viewBox="0 0 240 48"
                      className="mt-1 h-12 w-56 text-ink"
                      fill="none"
                    >
                      <path
                        d="M6 34c18-22 28 6 41-8s16 12 30 0 20 10 34-4 22 12 40-2 30 4 53-8"
                        stroke="currentColor"
                        strokeWidth="2.5"
                        strokeLinecap="round"
                      />
                    </svg>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </article>

        {/* 03 · Antifraude */}
        <article
          className="feature-sheet bg-maroon text-bone"
          style={sheetStyle(2)}
        >
          <div className="shell flex flex-col pb-10 pt-4 md:min-h-[78svh] md:pb-14 md:pt-5">
            <div className="flex items-baseline gap-4">
              <span className="text-sm font-semibold tabular-nums">03</span>
              <h3 className="text-[clamp(1.4rem,2.2vw,2rem)] font-semibold leading-tight tracking-[-0.02em]">
                Nadie inventa una entrega
              </h3>
            </div>

            <div className="mt-6 grid flex-1 items-center gap-8 md:mt-8 md:grid-cols-12 md:gap-10">
              <div className="order-2 md:order-1 md:col-span-5">
                <p className="max-w-[40ch] text-[17px] leading-relaxed text-bone md:text-lg">
                  La app marca GPS simulado, escaneos duplicados, reloj alterado y productos fuera del manifiesto. El panel los muestra como alertas del día para revisar antes de cerrar.
                </p>
                <ul className="mt-6 space-y-3 text-[15px] md:text-base">
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>GPS simulado y reloj adelantado.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Escaneos duplicados y bloqueos de PIN.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Productos fuera del manifiesto.</span>
                  </li>
                </ul>
              </div>

              <div className="order-1 md:order-2 md:col-span-7">
                <div
                  role="img"
                  aria-label="Tarjeta de alertas del panel: 7 alertas en 24 horas por reloj adelantado, productos fuera del manifiesto, bloqueo de PIN y GPS simulado."
                  className="mx-auto w-full max-w-[480px] rounded-[22px] bg-white p-5 text-ink shadow-[0_24px_50px_-32px_rgba(0,0,0,0.55)] md:p-6"
                >
                  <div className="flex items-end justify-between gap-4 border-b border-ink/10 pb-4">
                    <div>
                      <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                        Alertas (24 h)
                      </p>
                      <p className="mt-1 text-4xl font-semibold leading-none tracking-[-0.03em] text-brand">
                        7
                      </p>
                    </div>
                    <p className="max-w-[22ch] text-right text-sm text-muted">
                      Para revisar antes de cerrar el día
                    </p>
                  </div>

                  <ul className="space-y-2 pt-3 text-[15px]">
                    {ALERTS.map((alert) => (
                      <li
                        key={alert.label}
                        className="flex items-center justify-between gap-3 rounded-xl border border-ink/10 bg-paper px-3.5 py-2.5"
                      >
                        <span className="flex items-center gap-2.5 font-medium">
                          <TriangleAlert className="h-4 w-4 shrink-0 text-brand" aria-hidden="true" />
                          {alert.label}
                        </span>
                        <span className="font-semibold tabular-nums">{alert.count}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              </div>
            </div>
          </div>
        </article>

        {/* 04 · Excel */}
        <article
          className="feature-sheet bg-bone text-ink"
          style={sheetStyle(3)}
        >
          <div className="shell flex flex-col pb-10 pt-4 md:min-h-[78svh] md:pb-14 md:pt-5">
            <div className="flex items-baseline gap-4">
              <span className="text-sm font-semibold tabular-nums">04</span>
              <h3 className="text-[clamp(1.4rem,2.2vw,2rem)] font-semibold leading-tight tracking-[-0.02em]">
                Se cuadra en Excel
              </h3>
            </div>

            <div className="mt-6 grid flex-1 items-center gap-8 md:mt-8 md:grid-cols-12 md:gap-10">
              <div className="order-2 md:order-1 md:col-span-5">
                <p className="max-w-[40ch] text-[17px] leading-relaxed text-ink md:text-lg">
                  Cumplimiento por ruta, camión, conductor y fecha. Descarga el historial en Excel con entregas detalladas y señales antifraude, o en PDF para compartirlo.
                </p>
                <ul className="mt-6 space-y-3 text-[15px] md:text-base">
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Excel con 3 hojas: entregas, cumplimiento e información general.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>PDF listo para compartir con gerencia o con el cliente.</span>
                  </li>
                  <li className="flex gap-3">
                    <Check className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                    <span>Filtra por rango de fechas y por ruta.</span>
                  </li>
                </ul>
              </div>

              <div className="order-1 md:order-2 md:col-span-7">
                <div className="mx-auto w-full max-w-[620px]">
                  <div className="overflow-hidden rounded-[20px] border border-ink/15 bg-white p-2 shadow-[0_24px_50px_-32px_rgba(42,17,16,0.45)]">
                    <img
                      src="/img/producto-reportes.webp"
                      alt="Pantalla de Reportes de Rutiva con filtros de fecha y ruta, botones para descargar Excel y PDF, y vista previa del día."
                      width={1000}
                      height={700}
                      loading="lazy"
                      decoding="async"
                      className="aspect-[10/7] w-full rounded-[12px] object-cover"
                    />
                  </div>
                  <p className="mt-3 text-center text-sm text-muted">
                    Reportes reales del panel · Excel (.xlsx) o PDF por rango de fechas y ruta.
                  </p>
                </div>
              </div>
            </div>
          </div>
        </article>
      </div>
    </section>
  );
}
