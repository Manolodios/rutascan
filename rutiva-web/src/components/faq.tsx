import { faqs } from "@/lib/faq";

export function FAQ() {
  return (
    <section id="preguntas" aria-labelledby="faq-title">
      <div className="bg-maroon py-14 text-bone md:py-20">
        <div className="shell flex min-h-[22svh] flex-col justify-end md:min-h-[28svh]">
          <p className="text-sm font-semibold uppercase tracking-[0.18em] text-bone">
            06 · Antes de empezar
          </p>
          <h2
            id="faq-title"
            className="mt-4 text-[clamp(2.6rem,7.4vw,6.75rem)] font-semibold leading-[0.93] tracking-[-0.035em] text-bone"
          >
            Preguntas frecuentes
          </h2>
        </div>
      </div>

      <div>
        {faqs.map((item, index) => (
          <article
            key={item.q}
            className={index % 2 === 0 ? "bg-bone text-ink" : "bg-surface text-ink"}
          >
            <div className="shell grid gap-3 py-9 md:grid-cols-12 md:gap-8 md:py-12">
              <h3 className="text-[clamp(1.25rem,1.9vw,1.75rem)] font-semibold leading-snug tracking-[-0.01em] md:col-span-5">
                {item.q}
              </h3>
              <p className="text-[17px] leading-relaxed md:col-span-7 md:text-lg">
                {item.a}
              </p>
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
