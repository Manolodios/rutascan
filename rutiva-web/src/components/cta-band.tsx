import { WA_URL } from "@/lib/site";

export function CtaBand() {
  return (
    <section aria-label="Hablemos por WhatsApp" className="bg-maroon">
      <a
        href={WA_URL}
        target="_blank"
        rel="noopener noreferrer"
        className="group block overflow-hidden bg-maroon pb-3 text-bone transition-colors hover:bg-bone hover:text-maroon focus-visible:bg-bone focus-visible:text-maroon md:pb-5"
      >
        <div className="shell flex min-h-[46svh] flex-col justify-between gap-8 pt-8 md:min-h-[60svh] md:pt-10">
          <div className="flex items-start justify-between gap-6">
            <p className="max-w-[28ch] text-lg font-medium leading-snug md:text-xl">
              Un mensaje y te mostramos la demo con tus rutas.
            </p>
            <svg
              aria-hidden="true"
              viewBox="0 0 48 48"
              className="h-10 w-10 shrink-0 transition-transform group-hover:-translate-y-1 group-hover:translate-x-1 md:h-12 md:w-12"
              fill="none"
              stroke="currentColor"
              strokeWidth="3"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M12 36 36 12" />
              <path d="M16 12h20v20" />
            </svg>
          </div>

          <span className="block select-none whitespace-nowrap text-center text-[clamp(2.9rem,19.6vw,17.6rem)] font-semibold leading-[0.78] tracking-[-0.06em]">
            Hablemos
          </span>
        </div>
      </a>
    </section>
  );
}
