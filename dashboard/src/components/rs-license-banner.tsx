import { AlertTriangleIcon, OctagonXIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import type { LicenseInfo } from "@/lib/api";
import { formatDate } from "@/lib/format";

/**
 * Pieza 4 — Aviso de vencimiento en el panel.
 * Solo aparece cuando la licencia/ prueba está por vencer, vencida o
 * suspendida, para que el administrador no tenga que entrar a Licencia a
 * revisar fechas. El detalle completo sigue en `#/licencia`.
 */
export function RsLicenseBanner({ license }: { license: LicenseInfo | null }) {
	if (!license) return null;

	const suspended = license.subscription_status === "SUSPENDED";
	const expired = license.expired || license.subscription_status === "EXPIRED";
	if (!suspended && !expired && !license.expiring_soon) return null;

	const days = Math.max(0, Math.round(license.days_remaining));
	const trial = license.subscription_status === "TRIAL";
	const critical = suspended || expired;

	let title: string;
	let detail: string;
	if (suspended) {
		title = "Licencia suspendida";
		detail = "La operación está bloqueada. Escríbanos para reactivarla.";
	} else if (expired) {
		title = "Licencia vencida";
		detail = `Venció el ${formatDate(license.expiration_date)}. Renueve para seguir operando.`;
	} else if (trial) {
		title = `Su prueba termina en ${days} día${days === 1 ? "" : "s"}`;
		detail = `El ${formatDate(license.expiration_date)}. Active su plan para no detener la operación.`;
	} else {
		title = `Su licencia vence en ${days} día${days === 1 ? "" : "s"}`;
		detail = `El ${formatDate(license.expiration_date)}. Renueve para no detener la operación.`;
	}

	return (
		<div
			className={
				critical
					? "flex flex-wrap items-center gap-3 rounded-xl border border-destructive/40 bg-destructive/10 px-5 py-4 text-destructive text-sm"
					: "flex flex-wrap items-center gap-3 rounded-xl border border-amber-300/60 bg-amber-50 px-5 py-4 text-amber-900 text-sm dark:bg-amber-950/30 dark:text-amber-200"
			}
		>
			{critical ? (
				<OctagonXIcon aria-hidden="true" className="size-4 shrink-0" />
			) : (
				<AlertTriangleIcon aria-hidden="true" className="size-4 shrink-0" />
			)}
			<div className="min-w-0 flex-1">
				<strong>{title}.</strong> {detail}
			</div>
			<Button asChild size="sm" variant="outline">
				<a href="#/licencia">Ver licencia</a>
			</Button>
		</div>
	);
}
