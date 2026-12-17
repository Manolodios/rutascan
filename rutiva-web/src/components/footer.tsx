import Link from "next/link";
import { ArrowUpRight, Download } from "lucide-react";
import { LogoMark } from "@/components/logo";
import {
  APK_URLS,
  WA_PHONE_DISPLAY,
  WA_PHONE_TEL,
  WA_URL,
} from "@/lib/site";

const year = new Date().getFullYear();

const LETTER_BLOCKS = [
  { letter: "R", bg: "bg-bone", fg: "text-maroon", height: "h-full" },
  { letter: "U", bg: "bg-mustard", fg: "text-maroon", height: "h-[80%]" },
  { letter: "T", bg: "bg-sea", fg: "text-bone", height: "h-[94%]" },
  { letter: "I", bg: "bg-brand", fg: "text-bone", height: "h-[68%]" },
  { letter: "V", bg: "bg-bone", fg: "text-maroon", height: "h-[86%]" },
  { letter: "A", bg: "bg-mustard", fg: "text-maroon", height: "h-[74%]" },
];

const linkClass = "underline-offset-4 transition-colors hover:underline";

export function Footer() {
  return (
    <footer className="overflow-hidden bg-maroon text-bone">
      <div className="shell pb-8 pt-4 md:pb-10 md:pt-6">
        <div
          aria-hidden="true"
          className="flex h-[22svh] min-h-[160px] max-h-[280px] items-end gap-1 md:h-[28svh] md:min-h-[220px] md:max-h-[340px]"
        >
          {LETTER_BLOCKS.map((block) => (
            <div
              key={block.letter}
              className={`flex min-w-0 flex-1 items-center justify-center rounded-[4px] ${block.bg} ${block.fg} ${block.height}`}
            >
              <span className="select-none pb-1 text-[clamp(3.5rem,10.5vw,10rem)] font-semibold leading-none">
                {block.letter}
              </span>
            </div>
          ))}
        </div>
        <span className="sr-only">Rutiva</span>

        <div className="mt-12 grid grid-cols-2 gap-8 md:mt-16 md:grid-cols-12 md:gap-6">
          <div className="col-span-2 md:col-span-4">
            <div className="flex items-center gap-3">
              <LogoMark className="h-10 w-10 rounded-[12px] bg-bone text-maroon" />
              <span className="text-xl font-semibold tracking-[-0.02em]">Rutiva</span>
            </div>
            <p className="mt-4 max-w-[34ch] text-[15px] leading-relaxed text-bone">
              Control de rutas y entregas para distribuidoras en Venezuela. Escaneo QR sin señal, mapa en vivo y reportes.
            </p>
            <p className="mt-3 text-[15px] font-medium text-bone">Hecho en Venezuela.</p>
          </div>

          <div className="md:col-span-2">
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-bone">
              Producto
            </p>
            <ul className="mt-4 space-y-2.5 text-[15px]">
              <li>
                <Link href="#demo" className={linkClass}>
                  Demo pública
                </Link>
              </li>
              <li>
                <a href="/app/" className={linkClass}>
                  Entrar al panel
                </a>
              </li>
              <li>
                <Link href="#precios" className={linkClass}>
                  Precios
                </Link>
              </li>
            </ul>
          </div>

          <div className="md:col-span-2">
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-bone">
              Descargas
            </p>
            <ul className="mt-4 space-y-2.5 text-[15px]">
              <li>
                <a href={APK_URLS.modern} download className={`inline-flex items-start gap-2 ${linkClass}`}>
                  <Download className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                  Android (64 bits)
                </a>
              </li>
              <li>
                <a href={APK_URLS.legacy} download className={`inline-flex items-start gap-2 ${linkClass}`}>
                  <Download className="mt-1 h-4 w-4 shrink-0" aria-hidden="true" />
                  Android (32 bits)
                </a>
              </li>
            </ul>
            <p className="mt-3 text-xs text-bone">Android 7 o superior</p>
          </div>

          <div className="md:col-span-2">
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-bone">
              La página
            </p>
            <ul className="mt-4 space-y-2.5 text-[15px]">
              <li>
                <Link href="#como-funciona" className={linkClass}>
                  Cómo funciona
                </Link>
              </li>
              <li>
                <Link href="#funciones" className={linkClass}>
                  Funciones
                </Link>
              </li>
              <li>
                <Link href="#preguntas" className={linkClass}>
                  Preguntas frecuentes
                </Link>
              </li>
            </ul>
          </div>

          <div className="md:col-span-2">
            <p className="text-xs font-semibold uppercase tracking-[0.16em] text-bone">
              Contacto
            </p>
            <ul className="mt-4 space-y-2.5 text-[15px]">
              <li>
                <a
                  href={WA_URL}
                  target="_blank"
                  rel="noopener noreferrer"
                  className={linkClass}
                >
                  WhatsApp
                </a>
              </li>
              <li>
                <a href={`tel:${WA_PHONE_TEL}`} className={linkClass}>
                  {WA_PHONE_DISPLAY}
                </a>
              </li>
              <li className="text-bone">Cabimas, Zulia</li>
              <li className="text-bone">Venezuela</li>
            </ul>
          </div>
        </div>

        <div className="mt-12 flex flex-col gap-4 border-t border-bone/25 pt-6 text-sm text-bone md:mt-14 md:flex-row md:items-center md:justify-between">
          <div className="flex flex-col gap-1">
            <p>© {year} Rutiva. Todos los derechos reservados.</p>
            <p>Los datos de la demo son de una empresa ficticia.</p>
          </div>
          <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
            <a href="/terminos.html" className={linkClass}>
              Términos de servicio
            </a>
            <a href="/privacidad.html" className={linkClass}>
              Privacidad
            </a>
            <a
              href="#inicio"
              className="inline-flex h-11 items-center gap-2 rounded-full bg-bone px-5 text-sm font-semibold text-maroon transition-colors hover:bg-white focus-visible:outline-bone"
            >
              Volver arriba
              <ArrowUpRight className="h-4 w-4 -rotate-45" aria-hidden="true" />
            </a>
          </div>
        </div>
      </div>
    </footer>
  );
}
