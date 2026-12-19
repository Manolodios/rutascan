"use client";

import { useState, type CSSProperties } from "react";
import Link from "next/link";
import { Check, MessageCircle, Minus, Plus } from "lucide-react";
import { PRICING, WA_URL, monthlyPrice } from "@/lib/site";

const MAX_TRUCKS = 30;
const INCLUDES = ["Mapa en vivo", "Escaneo sin señal", "Reportes en Excel"];

export function Pricing() {
  const [trucks, setTrucks] = useState(4);
  const total = monthlyPrice(trucks);
  const isVolume = trucks >= PRICING.volumeFrom;
  const belowMinimum = !isVolume && trucks * PRICING.perTruck < PRICING.minimum;
  const savings = trucks * PRICING.perTruck - total;
  const pct = ((trucks - 1) / (MAX_TRUCKS - 1)) * 100;
  const truckLabel = trucks === 1 ? "camión" : "camiones";

  const detail = isVolume
    ? `${trucks} ${truckLabel} × $${PRICING.volumePrice} = $${total} al mes`
    : belowMinimum
      ? "Mínimo mensual aplicado"
      : `${trucks} ${truckLabel} × $${PRICING.perTruck} = $${total} al mes`;

  const hint = isVolume
    ? `Ahorras $${savings} al mes con la tarifa de volumen.`
    : `Con 10 camiones la tarifa baja a $${PRICING.volumePrice} por camión ($${PRICING.volumeFrom * PRICING.volumePrice}/mes).`;

  return (
    <section id="precios" aria-labelledby="pricing-title" className="bg-mustard py-20 text-ink md:py-28">
      <div className="shell">
        <p className="text-sm font-semibold uppercase tracking-[0.18em] text-ink">
          04 · Precios
        </p>

        <h2
          id="pricing-title"
          className="mt-5 max-w-[15ch] text-[clamp(2.6rem,8.2vw,7.5rem)] font-semibold leading-[0.95] tracking-[-0.04em] text-ink"
        >
          Desde{" "}
          <span className="inline-block rounded-[0.16em] bg-sea px-[0.12em] pb-[0.04em] text-white">
            $15
          </span>{" "}
          por camión al mes.
        </h2>

        <div className="mt-8 grid gap-8 md:mt-12 md:grid-cols-12 md:items-start">
          <div className="md:col-span-6">
            <p className="max-w-[46ch] text-lg leading-relaxed text-ink md:text-xl">
              Cada mes, mínimo $30. Desde 10 camiones, $12 por camión. 30 días de prueba, sin permanencia y pago por WhatsApp. La app Android y el panel web están incluidos.
            </p>

            <p className="mt-6 text-sm font-semibold uppercase tracking-[0.16em] text-ink">
              Lo incluye
            </p>
            <ul className="mt-3 flex flex-wrap gap-2.5">
              {INCLUDES.map((item) => (
                <li
                  key={item}
                  className="inline-flex items-center gap-2 rounded-full border-2 border-ink px-4 py-2 text-[15px] font-medium text-ink"
                >
                  <Check className="h-4 w-4" aria-hidden="true" />
                  {item}
                </li>
              ))}
            </ul>
          </div>

          <div className="flex flex-col items-start gap-4 md:col-span-6 md:items-end">
            <a
              href={WA_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex h-14 items-center justify-center gap-2 rounded-full bg-brand px-7 text-base font-semibold text-white transition-colors hover:bg-maroon focus-visible:outline-ink"
            >
              <MessageCircle className="h-5 w-5" aria-hidden="true" />
              Pedir demo por WhatsApp
            </a>
            <Link
              href="#demo"
              className="text-[15px] font-semibold text-ink underline underline-offset-4 transition-colors hover:decoration-2"
            >
              o prueba la demo ahora, sin hablar con nadie
            </Link>
          </div>
        </div>

        {/* Calculadora de un solo plan */}
        <div className="mt-12 rounded-[24px] border-2 border-ink bg-bone p-6 text-ink md:mt-16 md:p-8">
          <div className="grid gap-8 md:grid-cols-12 md:items-center md:gap-10">
            <div className="md:col-span-6">
              <p className="text-sm font-semibold uppercase tracking-[0.16em] text-maroon">
                Calculadora
              </p>
              <label
                htmlFor="trucks"
                className="mt-2 block text-[clamp(1.5rem,2.2vw,2rem)] font-semibold leading-tight tracking-[-0.02em]"
              >
                ¿Cuántos camiones tienes?
              </label>
              <p className="mt-2 text-[15px] text-muted">
                Desliza o ajusta con los botones y mira tu mensualidad.
              </p>

              <div className="mt-6 flex items-center gap-4">
                <button
                  type="button"
                  onClick={() => setTrucks((value) => Math.max(1, value - 1))}
                  disabled={trucks <= 1}
                  aria-label="Quitar un camión"
                  className="inline-flex h-12 w-12 shrink-0 items-center justify-center rounded-full border-2 border-ink text-ink transition-colors hover:bg-ink hover:text-bone disabled:cursor-not-allowed disabled:opacity-40"
                >
                  <Minus className="h-5 w-5" aria-hidden="true" />
                </button>

                <div className="min-w-0 flex-1">
                  <input
                    id="trucks"
                    type="range"
                    min={1}
                    max={MAX_TRUCKS}
                    step={1}
                    value={trucks}
                    onChange={(event) => setTrucks(Number(event.target.value))}
                    aria-valuetext={`${trucks} ${truckLabel}`}
                    className="range-brand"
                    style={{ "--pct": `${pct}%` } as CSSProperties}
                  />
                  <div className="flex justify-between text-xs text-muted" aria-hidden="true">
                    <span>1</span>
                    <span>30 camiones</span>
                  </div>
                </div>

                <button
                  type="button"
                  onClick={() => setTrucks((value) => Math.min(MAX_TRUCKS, value + 1))}
                  disabled={trucks >= MAX_TRUCKS}
                  aria-label="Agregar un camión"
                  className="inline-flex h-12 w-12 shrink-0 items-center justify-center rounded-full border-2 border-ink text-ink transition-colors hover:bg-ink hover:text-bone disabled:cursor-not-allowed disabled:opacity-40"
                >
                  <Plus className="h-5 w-5" aria-hidden="true" />
                </button>
              </div>

              <p className="mt-4 flex items-baseline gap-2">
                <span className="text-3xl font-semibold tabular-nums">{trucks}</span>
                <span className="text-base text-muted">{truckLabel}</span>
              </p>
            </div>

            <div className="rounded-[20px] bg-paper p-5 md:col-span-6 md:p-6">
              <output htmlFor="trucks" aria-live="polite" className="block">
                <span className="text-[clamp(3.5rem,6vw,5.5rem)] font-semibold leading-none tracking-[-0.04em] text-ink">
                  ${total}
                </span>
                <span className="ml-2 text-lg font-medium text-muted">/mes</span>
                <span className="mt-3 block text-[15px] font-medium text-ink">{detail}</span>
                <span className="mt-1 block text-sm text-muted">{hint}</span>
              </output>
              <p className="mt-5 border-t border-ink/10 pt-4 text-sm font-medium text-ink">
                30 días de prueba · Sin permanencia · Pago por WhatsApp
              </p>
            </div>
          </div>
        </div>

        <p className="mt-5 text-[15px] text-ink">
          ¿Tienes más de 30 camiones?{" "}
          <a
            href={WA_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="font-semibold underline underline-offset-4 hover:decoration-2"
          >
            Escríbenos por WhatsApp
          </a>{" "}
          y lo ajustamos.
        </p>
      </div>
    </section>
  );
}
