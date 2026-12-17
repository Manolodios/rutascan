/**
 * Copies the Next.js production build into <project>/landing, which the
 * Rutiva backend serves at http://127.0.0.1:8000/.
 *
 * Next emits the page at .next/server/app/index.html and the browser assets
 * under .next/static. The HTML references them as /_next/static/..., so the
 * static folder must land in landing/_next/static (not landing/_next).
 *
 * <project>/landing/_next is a generated folder: this script owns it and
 * rewrites it completely on every run. The same applies to landing/img and
 * landing/fonts, which mirror public/img and public/fonts.
 */
import { access, copyFile, cp, mkdir, rm } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, "..");
const nextDir = resolve(root, ".next");
const publicDir = resolve(root, "public");
const landing = resolve(root, "..", "landing");

const htmlSrc = resolve(nextDir, "server/app/index.html");
const staticSrc = resolve(nextDir, "static");

try {
  await access(htmlSrc);
  await access(staticSrc);
} catch {
  console.error(
    '[rutiva] falta el build de Next - ejecute primero "npm run build"',
  );
  process.exit(1);
}

await rm(resolve(landing, "_next"), { recursive: true, force: true });
await mkdir(resolve(landing, "_next"), { recursive: true });
await cp(staticSrc, resolve(landing, "_next/static"), { recursive: true });

await copyFile(htmlSrc, resolve(landing, "index.html"));

// SEO, legales e iconos: viven en public/ para que `next build` y este script no los pierdan.
for (const file of [
  "robots.txt",
  "sitemap.xml",
  "terminos.html",
  "privacidad.html",
  "favicon.ico",
  "favicon.svg",
  "apple-touch-icon.png",
  "og.png",
]) {
  try {
    await copyFile(resolve(publicDir, file), resolve(landing, file));
  } catch {
    // optional
  }
}

// Carpetas estáticas (capturas del producto y fuentes locales).
for (const dir of ["img", "fonts"]) {
  const src = resolve(publicDir, dir);
  const dest = resolve(landing, dir);
  try {
    await access(src);
  } catch {
    continue;
  }
  await rm(dest, { recursive: true, force: true });
  await cp(src, dest, { recursive: true });
}

console.log(`[rutiva] landing copiada a ${landing}`);
