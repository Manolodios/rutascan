"use client";

import { useState } from "react";
import { ArrowUpRight, Check, Copy } from "lucide-react";
import { APP_URL, DEMO_CREDENTIALS } from "@/lib/site";

type CopyKey = "adminCedula" | "adminPin";

const CREDENTIAL_ROWS: Array<{ key: CopyKey; label: string; value: string }> = [
  { key: "adminCedula", label: "Cédula", value: DEMO_CREDENTIALS.adminCedula },
  { key: "adminPin", label: "PIN", value: DEMO_CREDENTIALS.adminPin },
];

export function DemoSection() {
  const [copied, setCopied] = useState<CopyKey | null>(null);

  async function copyValue(key: CopyKey, value: string) {
    try {
      if (navigator.clipboard?.writeText) {
        await navigator.clipboard.writeText(value);
      } else {
        throw new Error("Clipboard no disponible");
      }
    } catch {
      const textarea = document.createElement("textarea");
      textarea.value = value;
      textarea.setAttribute("readonly", "");
      textarea.style.position = "fixed";
      textarea.style.opacity = "0";
      document.body.appendChild(textarea);
      textarea.select();
      try {
        document.execCommand("copy");
      } catch {
        /* sin portapapeles */
      }
      document.body.removeChild(textarea);
    }

    setCopied(key);
    window.setTimeout(() => {
      setCopied((current) => (current === key ? null : current));
    }, 2000);
  }

  return (
    <section id="demo" aria-labelledby="demo-title" className="bg-sea py-20 text-white md:py-28">
      <div className="shell grid gap-10 lg:grid-cols-12 lg:items-start lg:gap-12">
        <div className="lg:col-span-6">
          <p className="text-sm font-semibold uppercase tracking-[0.18em] text-white">
            05 · Demo
          </p>
          <h2
            id="demo-title"
            className="mt-4 max-w-[12ch] text-[clamp(2.75rem,5.8vw,5.25rem)] font-semibold leading-[0.94] tracking-[-0.03em] text-white"
          >
            La demo está abierta.
          </h2>
          <p className="mt-6 max-w-[44ch] text-lg leading-relaxed text-white md:text-xl">
            Entra al panel con estos datos y recorre rutas, mapa, camiones y reportes. Es una empresa de ejemplo en Cabimas y la demo es de solo lectura: puedes mirar todo sin romper nada.
          </p>

          <ul className="mt-8 space-y-3 text-white">
            <li className="flex items-start gap-3">
              <Check className="mt-1 h-5 w-5 shrink-0" aria-hidden="true" />
              <span>
                Abre <strong>rutascan.onrender.com/app/</strong> y pulsa «Ver credenciales de demostración», o escribe los datos de la tarjeta.
              </span>
            </li>
            <li className="flex items-start gap-3">
              <Check className="mt-1 h-5 w-5 shrink-0" aria-hidden="true" />
              <span>Dentro puedes navegar por Panel, Mapa en vivo, Rutas, Camiones y Reportes.</span>
            </li>
            <li className="flex items-start gap-3">
              <Check className="mt-1 h-5 w-5 shrink-0" aria-hidden="true" />
              <span>La app del conductor también tiene usuario de demostración.</span>
            </li>
          </ul>

          <div className="mt-8">
            <a
              href={APP_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex h-14 items-center justify-center gap-2 rounded-full bg-white px-7 text-base font-semibold text-deep transition-colors hover:bg-bone focus-visible:outline-white"
            >
              Abrir el panel demo
              <ArrowUpRight className="h-5 w-5" aria-hidden="true" />
            </a>
          </div>
        </div>

        <div className="lg:col-span-6">
          <div className="rounded-[24px] bg-paper p-6 text-ink md:p-8">
            <div className="flex items-start justify-between gap-4">
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.14em] text-muted">
                  Acceso al panel
                </p>
                <p className="mt-1 text-xl font-semibold leading-snug">
                  {DEMO_CREDENTIALS.company}
                </p>
                <p className="text-[15px] text-muted">
                  Empresa de ejemplo · {DEMO_CREDENTIALS.city}
                </p>
              </div>
              <span className="hidden shrink-0 rounded-full bg-ink px-3 py-1.5 text-xs font-semibold text-bone sm:inline-flex">
                Solo lectura
              </span>
            </div>

            <dl className="mt-6 space-y-3">
              {CREDENTIAL_ROWS.map((row) => {
                const isCopied = copied === row.key;
                return (
                  <div
                    key={row.key}
                    className="flex items-center justify-between gap-3 rounded-2xl border border-ink/10 bg-white px-4 py-3"
                  >
                    <div className="min-w-0">
                      <dt className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                        {row.label}
                      </dt>
                      <dd className="text-xl font-semibold tabular-nums tracking-[0.02em] text-ink">
                        {row.value}
                      </dd>
                    </div>
                    <button
                      type="button"
                      onClick={() => copyValue(row.key, row.value)}
                      aria-label={
                        isCopied
                          ? row.key === "adminPin"
                            ? "PIN copiado"
                            : "Cédula copiada"
                          : row.key === "adminPin"
                            ? "Copiar PIN de la demo"
                            : "Copiar cédula de la demo"
                      }
                      className="inline-flex h-11 min-w-11 shrink-0 items-center justify-center gap-2 rounded-full border-2 border-ink px-4 text-sm font-semibold text-ink transition-colors hover:bg-ink hover:text-bone"
                    >
                      {isCopied ? (
                        <>
                          <Check className="h-4 w-4" aria-hidden="true" />
                          Copiado
                        </>
                      ) : (
                        <>
                          <Copy className="h-4 w-4" aria-hidden="true" />
                          Copiar
                        </>
                      )}
                    </button>
                  </div>
                );
              })}
            </dl>

            <p className="mt-4 rounded-2xl bg-bone px-4 py-3 text-[15px] leading-relaxed text-ink">
              En el login también puedes pulsar <strong>«Ver credenciales de demostración»</strong> para entrar directo.
            </p>

            <div className="mt-6 border-t border-ink/10 pt-5">
              <p className="text-xs font-semibold uppercase tracking-[0.14em] text-muted">
                App del conductor
              </p>
              <p className="mt-2 text-[15px] leading-relaxed text-ink">
                Entra en la app con cédula <strong>{DEMO_CREDENTIALS.driverCedula}</strong> y PIN{" "}
                <strong>{DEMO_CREDENTIALS.driverPin}</strong>.
              </p>
              <p className="mt-3 text-sm text-muted">
                Los datos de la demo son de una empresa ficticia.
              </p>
            </div>

            <p role="status" aria-live="polite" className="sr-only">
              {copied ? "Dato copiado al portapapeles." : ""}
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}
