import { ChartNoAxesColumn, Package, ScanLine, Truck, WifiOff } from "lucide-react";

export function HowItWorks() {
  return (
    <section id="como-funciona" aria-labelledby="how-title">
      <div className="bg-bone pb-12 pt-20 text-ink md:pb-16 md:pt-28">
        <div className="shell grid gap-6 md:grid-cols-12 md:items-end">
          <div className="md:col-span-7">
            <p className="text-sm font-semibold uppercase tracking-[0.18em] text-maroon">
              02 · Cómo funciona
            </p>
            <h2
              id="how-title"
              className="mt-4 text-[clamp(2.5rem,6vw,5.25rem)] font-semibold leading-[0.95] tracking-[-0.03em] text-ink"
            >
              Del manifiesto al <span className="text-maroon">cierre del día</span>
            </h2>
          </div>
          <p className="text-lg leading-relaxed text-muted md:col-span-5 md:pb-2">
            La oficina y el camión trabajan sobre la misma información. Cuatro momentos, cero llamadas para preguntar dónde va la mercancía.
          </p>
        </div>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4">
        {/* 01 · Manifiesto */}
        <article className="flex min-h-[520px] flex-col justify-between gap-10 bg-mustard p-6 text-ink sm:p-8 lg:min-h-[76svh] lg:p-9 xl:p-10">
          <div>
            <div className="flex items-center justify-between gap-4">
              <span className="text-sm font-semibold uppercase tracking-[0.16em]">Paso 01</span>
              <span
                aria-hidden="true"
                className="inline-flex h-11 w-11 items-center justify-center rounded-full border-2 border-ink"
              >
                <Package className="h-5 w-5" />
              </span>
            </div>
            <h3 className="mt-5 text-[clamp(1.75rem,2.15vw,2.5rem)] font-semibold leading-[1.02] tracking-[-0.02em]">
              Primero se arma el manifiesto.
            </h3>
            <p className="mt-4 max-w-[34ch] text-[17px] leading-relaxed md:text-lg">
              Sube clientes, productos y camiones. Cada ruta queda asignada antes de que el camión salga.
            </p>
          </div>

          <div className="rounded-[20px] bg-paper p-5 text-ink shadow-[0_18px_40px_-30px_rgba(42,17,16,0.5)]">
            <div className="flex items-start justify-between gap-3 border-b border-ink/10 pb-3">
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                  Ruta 01 · Cabimas
                </p>
                <p className="mt-0.5 font-semibold">Manifiesto del día</p>
              </div>
              <span className="shrink-0 rounded-full bg-ink px-2.5 py-1 text-[11px] font-semibold text-bone">
                3 clientes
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
              <li className="flex justify-between gap-3 py-2.5">
                <span>Arroz Primor 1 kg</span>
                <span className="font-semibold tabular-nums">×6</span>
              </li>
            </ul>
            <p className="pt-1 text-xs text-muted">26 unidades · carga lista para salir</p>
          </div>
        </article>

        {/* 02 · Sale el camión */}
        <article className="flex min-h-[520px] flex-col justify-between gap-10 bg-maroon p-6 text-bone sm:p-8 lg:min-h-[76svh] lg:p-9 xl:p-10">
          <div>
            <div className="flex items-center justify-between gap-4">
              <span className="text-sm font-semibold uppercase tracking-[0.16em]">Paso 02</span>
              <span
                aria-hidden="true"
                className="inline-flex h-11 w-11 items-center justify-center rounded-full border-2 border-current"
              >
                <Truck className="h-5 w-5" />
              </span>
            </div>
            <h3 className="mt-5 text-[clamp(1.75rem,2.15vw,2.5rem)] font-semibold leading-[1.02] tracking-[-0.02em]">
              Después sale el camión.
            </h3>
            <p className="mt-4 max-w-[34ch] text-[17px] leading-relaxed md:text-lg">
              El conductor abre su ruta en el teléfono y arranca. La oficina ve la salida y la última posición en el mapa.
            </p>
          </div>

          <div className="rounded-[20px] bg-paper p-5 text-ink shadow-[0_18px_40px_-30px_rgba(42,17,16,0.5)]">
            <div className="flex items-start justify-between gap-3">
              <div>
                <p className="font-semibold tracking-wide">P84LS6V</p>
                <p className="text-sm text-muted">Chevrolet NHR 2024</p>
              </div>
              <span className="shrink-0 rounded-full bg-brand px-2.5 py-1 text-[11px] font-semibold text-white">
                En ruta
              </span>
            </div>
            <p className="mt-3 text-sm">
              <span className="text-muted">Conductor</span>{" "}
              <span className="font-medium">Jhonny Pirela</span>
            </p>
            <div className="mt-4 h-2 w-full overflow-hidden rounded-full bg-ink/10" aria-hidden="true">
              <div className="h-full w-1/3 rounded-full bg-brand" />
            </div>
            <div className="mt-2 flex justify-between gap-3 text-xs text-muted">
              <span>8 líneas · 12 unidades</span>
              <span className="font-semibold text-ink">4 entregadas</span>
            </div>
          </div>
        </article>

        {/* 03 · Escaneo */}
        <article className="flex min-h-[520px] flex-col justify-between gap-10 bg-sea p-6 text-white sm:p-8 lg:min-h-[76svh] lg:p-9 xl:p-10">
          <div>
            <div className="flex items-center justify-between gap-4">
              <span className="text-sm font-semibold uppercase tracking-[0.16em]">Paso 03</span>
              <span
                aria-hidden="true"
                className="inline-flex h-11 w-11 items-center justify-center rounded-full border-2 border-current"
              >
                <ScanLine className="h-5 w-5" />
              </span>
            </div>
            <h3 className="mt-5 text-[clamp(1.75rem,2.15vw,2.5rem)] font-semibold leading-[1.02] tracking-[-0.02em]">
              En la calle se escanea.
            </h3>
            <p className="mt-4 max-w-[34ch] text-[17px] leading-relaxed md:text-lg">
              Cada producto se verifica con QR. Si se cae la señal, el registro espera en el teléfono y sube después.
            </p>
          </div>

          <div className="rounded-[20px] bg-paper p-5 text-ink shadow-[0_18px_40px_-30px_rgba(42,17,16,0.5)]">
            <div className="flex items-start justify-between gap-3">
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                  Escaneo QR
                </p>
                <p className="mt-1 font-semibold">Aceite Vatel 1 L ×8</p>
              </div>
              <span className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-sea text-white">
                <ScanLine className="h-4 w-4" aria-hidden="true" />
              </span>
            </div>
            <div className="mt-4 rounded-xl border border-ink/10 bg-white px-3.5 py-2.5">
              <p className="text-sm font-medium">Bodega La Rosa</p>
              <p className="text-xs text-muted">Entregado 10:42 a. m. · Cabimas, Zulia</p>
            </div>
            <p className="mt-3 inline-flex items-center gap-2 rounded-full bg-mustard px-3 py-1.5 text-xs font-semibold text-ink">
              <WifiOff className="h-3.5 w-3.5" aria-hidden="true" />
              Guardado sin señal
            </p>
          </div>
        </article>

        {/* 04 · Cierre del día */}
        <article className="flex min-h-[520px] flex-col justify-between gap-10 bg-brand p-6 text-white sm:p-8 lg:min-h-[76svh] lg:p-9 xl:p-10">
          <div>
            <div className="flex items-center justify-between gap-4">
              <span className="text-sm font-semibold uppercase tracking-[0.16em]">Paso 04</span>
              <span
                aria-hidden="true"
                className="inline-flex h-11 w-11 items-center justify-center rounded-full border-2 border-current"
              >
                <ChartNoAxesColumn className="h-5 w-5" />
              </span>
            </div>
            <h3 className="mt-5 text-[clamp(1.75rem,2.15vw,2.5rem)] font-semibold leading-[1.02] tracking-[-0.02em]">
              Al final se cuadra todo.
            </h3>
            <p className="mt-4 max-w-[34ch] text-[17px] leading-relaxed md:text-lg">
              El panel muestra cumplimiento, rechazos y devoluciones. Exporta el día en Excel o PDF y cierra sin cuaderno.
            </p>
          </div>

          <div className="rounded-[20px] bg-paper p-5 text-ink shadow-[0_18px_40px_-30px_rgba(42,17,16,0.5)]">
            <div className="flex items-start justify-between gap-3">
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.12em] text-muted">
                  Cierre del día
                </p>
                <p className="mt-1 text-3xl font-semibold leading-none tracking-[-0.03em]">36.7%</p>
              </div>
              <span className="inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-maroon text-white">
                <ChartNoAxesColumn className="h-4 w-4" aria-hidden="true" />
              </span>
            </div>
            <p className="mt-2 text-sm text-muted">11 de 30 unidades entregadas</p>
            <div className="mt-3 h-2 w-full overflow-hidden rounded-full bg-ink/10" aria-hidden="true">
              <div className="h-full w-[37%] rounded-full bg-maroon" />
            </div>
            <div className="mt-4 flex items-center justify-between gap-3 border-t border-ink/10 pt-3 text-sm">
              <span>
                Rechazos: <strong>2</strong>
              </span>
              <span className="rounded-full bg-ink px-2.5 py-1 text-xs font-semibold text-bone">
                Excel / PDF
              </span>
            </div>
          </div>
        </article>
      </div>
    </section>
  );
}
