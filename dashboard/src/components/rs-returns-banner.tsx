import { AlertTriangleIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import type { DashboardSummary, LiveMap } from "@/lib/api";

/**
 * Pieza 5 — Devoluciones pendientes con acceso directo.
 * Enlaza a la ruta del día con más rechazos (`#/rutas?ruta=<id>`), que abre
 * el manifiesto ya filtrado para resolver la devolución sin buscar a mano.
 */
export function RsReturnsBanner({
	summary,
	liveMap,
}: {
	summary: DashboardSummary;
	liveMap: LiveMap;
}) {
	const pending = summary.deliveries.returns_pending;
	if (pending <= 0) return null;

	const route = [...liveMap.trucks]
		.filter((truck) => truck.counts.rejected > 0)
		.sort((a, b) => b.counts.rejected - a.counts.rejected)[0];

	return (
		<div className="flex flex-wrap items-center gap-3 rounded-xl border border-amber-300/60 bg-amber-50 px-5 py-4 text-amber-900 text-sm dark:bg-amber-950/30 dark:text-amber-200">
			<AlertTriangleIcon aria-hidden="true" className="size-4 shrink-0" />
			<div className="min-w-0 flex-1">
				<strong>
					{pending} devolución{pending === 1 ? "" : "es"} pendiente
					{pending === 1 ? "" : "s"}:
				</strong>{" "}
				ítems rechazados que deben reingresar a bodega al finalizar la ruta.
			</div>
			{route ? (
				<Button asChild size="sm" variant="outline">
					<a href={`#/rutas?ruta=${route.route_id}`}>
						Ver ruta {route.truck.license_plate}
					</a>
				</Button>
			) : (
				<Button asChild size="sm" variant="outline">
					<a href="#/rutas">Ver rutas</a>
				</Button>
			)}
		</div>
	);
}
