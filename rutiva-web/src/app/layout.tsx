import type { Metadata, Viewport } from "next";
import "./globals.css";

const siteUrl = "https://rutascan.onrender.com";
const title = "Rutiva — La ruta sigue, con o sin señal";
const description =
  "Control de rutas y entregas para distribuidoras en Venezuela. Escaneo QR sin señal, mapa en vivo y reportes en Excel. Desde $15 por camión al mes. 30 días de prueba, sin permanencia.";

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title,
  description,
  applicationName: "Rutiva",
  keywords: [
    "control de rutas",
    "entregas",
    "distribuidoras Venezuela",
    "escaneo QR sin señal",
    "app de reparto",
    "logística Cabimas",
    "mapa en vivo",
    "reportes Excel",
    "Rutiva",
  ],
  alternates: {
    canonical: "/",
  },
  icons: {
    icon: [
      { url: "/favicon.svg", type: "image/svg+xml" },
      { url: "/favicon.ico", sizes: "any" },
    ],
    apple: "/apple-touch-icon.png",
  },
  openGraph: {
    type: "website",
    locale: "es_VE",
    url: "/",
    siteName: "Rutiva",
    title,
    description,
    images: [
      {
        url: "/og.png",
        width: 1200,
        height: 630,
        alt: "Rutiva: La ruta sigue. Control de rutas y entregas con o sin señal. Desde $15 por camión al mes.",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title,
    description,
    images: ["/og.png"],
  },
  robots: {
    index: true,
    follow: true,
  },
  formatDetection: {
    telephone: false,
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#e2dccf",
  colorScheme: "light",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="es" className="h-full antialiased">
      <head>
        <link
          rel="preload"
          href="/fonts/roundo-600.woff2"
          as="font"
          type="font/woff2"
          crossOrigin="anonymous"
        />
        <link
          rel="preload"
          href="/fonts/roundo-400.woff2"
          as="font"
          type="font/woff2"
          crossOrigin="anonymous"
        />
      </head>
      <body className="flex min-h-full flex-col">{children}</body>
    </html>
  );
}
