"use client";

/* eslint-disable @next/next/no-img-element */

import { useRef, useState, type KeyboardEvent } from "react";
import Link from "next/link";
import { ArrowUpRight } from "lucide-react";

const VIEWS = [
  {
    id: "panel",
    label: "Panel",
    src: "/img/producto-panel.webp",
    alt: "Panel de operación de Rutiva con camiones en ruta, cumplimiento de entregas, ítems por entregar, alertas y actividad de escaneos.",
    caption:
      "Camiones en ruta, cumplimiento de entregas, ítems por entregar y alertas del día en una sola pantalla.",
  },
  {
    id: "mapa",
    label: "Mapa en vivo",
    src: "/img/producto-mapa.webp",
    alt: "Mapa en vivo de Rutiva mostrando la última posición de los camiones sobre el mapa de Cabimas.",
    caption:
      "La última posición de cada camión sobre OpenStreetMap, con actualización automática cada 10 segundos.",
  },
  {
    id: "rutas",
    label: "Rutas",
    src: "/img/producto-rutas.webp",
    alt: "Vista de Rutas de Rutiva con tres rutas del día, sus vehículos, conductores, avance de entregas y manifiesto.",
    caption:
      "Cada ruta con su vehículo, conductor, avance de entregas, rechazos y acceso al manifiesto.",
  },
  {
    id: "camiones",
    label: "Camiones",
    src: "/img/producto-camiones.webp",
    alt: "Vista de Camiones de Rutiva con placas, modelos, conductores asignados, estado y ruta de hoy.",
    caption:
      "Placas, modelos, conductor asignado y ruta de hoy para toda la flota, en una sola tabla.",
  },
  {
    id: "reportes",
    label: "Reportes",
    src: "/img/producto-reportes.webp",
    alt: "Vista de Reportes de Rutiva con filtros de fecha y ruta, descarga en Excel y PDF, y vista previa del día.",
    caption:
      "Descarga el historial en Excel o PDF por rango de fechas y ruta, con cumplimiento y alertas.",
  },
] as const;

export function Showcase() {
  const [active, setActive] = useState(0);
  const tabRefs = useRef<Array<HTMLButtonElement | null>>([]);
  const view = VIEWS[active];

  function handleKeyDown(event: KeyboardEvent<HTMLButtonElement>, index: number) {
    let next = index;
    if (event.key === "ArrowRight") next = (index + 1) % VIEWS.length;
    else if (event.key === "ArrowLeft") next = (index - 1 + VIEWS.length) % VIEWS.length;
    else if (event.key === "Home") next = 0;
    else if (event.key === "End") next = VIEWS.length - 1;
    else return;

    event.preventDefault();
    setActive(next);
    tabRefs.current[next]?.focus();
  }

  return (
    <section id="producto" aria-labelledby="showcase-title" className="bg-bone py-20 text-ink md:py-28">
      <div className="shell">
        <div className="grid gap-6 md:grid-cols-12 md:items-end">
          <div className="md:col-span-7">
            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-maroon">
              01 · El panel
            </p>
            <h2
              id="showcase-title"
              className="mt-4 text-[clamp(2.75rem,6.5vw,6rem)] font-semibold leading-[0.92] tracking-[-0.035em] text-ink"
            >
              El panel, <span className="text-maroon">por dentro</span>
            </h2>
          </div>
          <p className="text-lg leading-relaxed text-muted md:col-span-5 md:pb-2">
            Lo que ve la oficina mientras el camión está en la calle. Capturas reales del panel de Rutiva, con datos de demostración.
          </p>
        </div>

        <div
          role="tablist"
          aria-label="Vistas del panel"
          className="no-scrollbar -mx-1 mt-10 flex gap-2 overflow-x-auto px-1 pb-1"
        >
          {VIEWS.map((item, index) => {
            const selected = index === active;
            return (
              <button
                key={item.id}
                ref={(element) => {
                  tabRefs.current[index] = element;
                }}
                type="button"
                role="tab"
                id={`showcase-tab-${item.id}`}
                aria-selected={selected}
                aria-controls="showcase-panel"
                tabIndex={selected ? 0 : -1}
                onClick={() => setActive(index)}
                onKeyDown={(event) => handleKeyDown(event, index)}
                className={
                  selected
                    ? "inline-flex h-11 shrink-0 items-center rounded-full border border-ink bg-ink px-5 text-[15px] font-medium text-bone focus-visible:outline-ink"
                    : "inline-flex h-11 shrink-0 items-center rounded-full border border-ink/25 px-5 text-[15px] font-medium text-ink transition-colors hover:border-ink hover:bg-paper"
                }
              >
                {item.label}
              </button>
            );
          })}
        </div>

        <div
          role="tabpanel"
          id="showcase-panel"
          aria-labelledby={`showcase-tab-${view.id}`}
          tabIndex={0}
          className="mt-6 rounded-[24px] md:mt-8"
        >
          <div className="overflow-hidden rounded-[24px] border border-ink/15 bg-white shadow-[0_28px_60px_-42px_rgba(42,17,16,0.5)]">
            <div className="flex items-center gap-3 border-b border-ink/10 bg-paper px-4 py-3 md:px-5">
              <div className="flex gap-1.5" aria-hidden="true">
                <span className="h-3 w-3 rounded-full bg-brand" />
                <span className="h-3 w-3 rounded-full bg-mustard" />
                <span className="h-3 w-3 rounded-full bg-sea" />
              </div>
              <div className="mx-auto hidden h-7 w-full max-w-sm items-center justify-center rounded-full border border-ink/10 bg-white px-4 text-xs font-medium text-muted sm:flex">
                rutascan.onrender.com/app
              </div>
              <span className="ml-auto shrink-0 rounded-full bg-ink px-2.5 py-1 text-[11px] font-semibold uppercase tracking-[0.08em] text-bone sm:ml-0">
                Demo
              </span>
            </div>
            <div className="bg-white p-2 md:p-3">
              <img
                key={view.id}
                src={view.src}
                alt={view.alt}
                width={1000}
                height={700}
                loading="lazy"
                decoding="async"
                className="aspect-[10/7] w-full rounded-[14px] border border-ink/10 object-cover"
              />
            </div>
          </div>

          <div className="mt-5 grid gap-3 md:grid-cols-12 md:items-start">
            <p className="text-sm font-semibold tabular-nums text-maroon md:col-span-2">
              {String(active + 1).padStart(2, "0")} / {String(VIEWS.length).padStart(2, "0")}
            </p>
            <p className="text-lg leading-relaxed text-ink md:col-span-8">{view.caption}</p>
            <Link
              href="#demo"
              className="inline-flex items-center gap-1.5 text-[15px] font-semibold text-maroon underline-offset-4 hover:underline md:col-span-2 md:justify-end"
            >
              Ver demo
              <ArrowUpRight className="h-4 w-4" aria-hidden="true" />
            </Link>
          </div>
        </div>
      </div>
    </section>
  );
}
