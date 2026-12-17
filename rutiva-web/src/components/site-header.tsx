"use client";

import { useState } from "react";
import Link from "next/link";
import { Menu, MessageCircle, X } from "lucide-react";
import { Logo } from "@/components/logo";
import { APP_URL, WA_URL } from "@/lib/site";

const NAV_LINKS = [
  { href: "#como-funciona", label: "Cómo funciona" },
  { href: "#funciones", label: "Funciones" },
  { href: "#precios", label: "Precios" },
  { href: "#demo", label: "Demo" },
  { href: "#preguntas", label: "Preguntas" },
];

export function SiteHeader() {
  const [open, setOpen] = useState(false);

  return (
    <header className="sticky top-0 z-50 border-b border-ink/10 bg-bone/95 backdrop-blur-md">
      <div className="shell flex h-16 items-center justify-between gap-4 md:h-[72px]">
        <Link
          href="#inicio"
          aria-label="Rutiva, ir al inicio"
          className="rounded-md"
          onClick={() => setOpen(false)}
        >
          <Logo />
        </Link>

        <nav aria-label="Navegación principal" className="hidden lg:block">
          <ul className="flex items-center gap-7">
            {NAV_LINKS.map((link) => (
              <li key={link.href}>
                <Link
                  href={link.href}
                  className="text-[15px] font-medium text-ink underline-offset-4 transition-colors hover:text-maroon hover:underline"
                >
                  {link.label}
                </Link>
              </li>
            ))}
          </ul>
        </nav>

        <div className="flex items-center gap-2 sm:gap-3">
          <a
            href={APP_URL}
            className="hidden items-center rounded-md px-2 py-2 text-[15px] font-medium text-ink underline-offset-4 transition-colors hover:text-maroon hover:underline min-[480px]:inline-flex"
          >
            Entrar al panel
          </a>
          <a
            href={WA_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="hidden h-11 items-center gap-2 rounded-full bg-brand px-5 text-[15px] font-semibold text-white transition-colors hover:bg-maroon focus-visible:outline-ink sm:inline-flex"
          >
            <MessageCircle className="h-[18px] w-[18px]" aria-hidden="true" />
            Pedir demo
          </a>
          <button
            type="button"
            className="inline-flex h-11 w-11 items-center justify-center rounded-full border border-ink/25 text-ink lg:hidden"
            aria-expanded={open}
            aria-controls="mobile-menu"
            aria-label={open ? "Cerrar menú" : "Abrir menú"}
            onClick={() => setOpen((value) => !value)}
          >
            {open ? (
              <X className="h-5 w-5" aria-hidden="true" />
            ) : (
              <Menu className="h-5 w-5" aria-hidden="true" />
            )}
          </button>
        </div>
      </div>

      {open ? (
        <div
          id="mobile-menu"
          className="absolute inset-x-0 top-full border-t border-ink/10 bg-bone shadow-[0_24px_40px_-28px_rgba(42,17,16,0.45)] lg:hidden"
        >
          <nav aria-label="Navegación móvil" className="shell py-4">
            <ul className="flex flex-col">
              {NAV_LINKS.map((link) => (
                <li key={link.href}>
                  <Link
                    href={link.href}
                    onClick={() => setOpen(false)}
                    className="flex min-h-12 items-center border-b border-ink/10 text-base font-medium text-ink"
                  >
                    {link.label}
                  </Link>
                </li>
              ))}
              <li>
                <a
                  href={APP_URL}
                  onClick={() => setOpen(false)}
                  className="flex min-h-12 items-center border-b border-ink/10 text-base font-medium text-ink"
                >
                  Entrar al panel
                </a>
              </li>
            </ul>
            <a
              href={WA_URL}
              target="_blank"
              rel="noopener noreferrer"
              onClick={() => setOpen(false)}
              className="mt-4 inline-flex h-12 w-full items-center justify-center gap-2 rounded-full bg-brand px-5 text-base font-semibold text-white"
            >
              <MessageCircle className="h-5 w-5" aria-hidden="true" />
              Pedir demo por WhatsApp
            </a>
          </nav>
        </div>
      ) : null}
    </header>
  );
}
