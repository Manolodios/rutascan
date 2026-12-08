import { CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { DashboardCard } from "@/components/dashboard-card";
import { Progress } from "@/components/ui/progress";
import type { DashboardSummary } from "@/lib/api";
import { UserRoundCheckIcon, UserRoundXIcon } from "lucide-react";

/**
 * Pieza 2 — Conductores activos hoy.
 * Cruza la plantilla de conductores con los que ya generaron al menos un
 * escaneo desde la medianoche local, para detectar quién no ha arrancado.
 */
export function RsDriversStatus({ summary }: { summary: DashboardSummary }) {
	const total = summary.drivers?.total ?? 0;
	const active = summary.drivers?.active_today ?? 0;
	const pending = Math.max(total - active, 0);
	const pct = total > 0 ? Math.round((active / total) * 100) : 0;

	return (
		<DashboardCard className="gap-0">
			<CardHeader className="border-b">
				<CardTitle className="text-base">Conductores hoy</CardTitle>
				<CardDescription>
					{total === 0
						? "Todavía no hay conductores registrados."
						: `${active} de ${total} con actividad`}
				</CardDescription>
			</CardHeader>
			<CardContent className="flex h-full flex-col justify-center gap-3 px-5 py-4">
				{total === 0 ? (
					<p className="text-muted-foreground text-xs">
						Registra conductores en{" "}
						<a
							className="text-foreground underline underline-offset-4"
							href="#/usuarios"
						>
							Usuarios
						</a>{" "}
						para ver su avance aquí.
					</p>
				) : (
					<>
						<div className="flex items-baseline gap-2">
							<span className="font-semibold text-2xl tabular-nums">
								{active}
							</span>
							<span className="text-muted-foreground text-xs">
								de {total} conductores
							</span>
							<span className="ml-auto text-muted-foreground text-xs tabular-nums">
								{pct}%
							</span>
						</div>
						<Progress
							aria-label={`${pct}% de conductores con actividad`}
							className="h-1.5"
							value={pct}
						/>
						<p className="flex items-center gap-1.5 text-muted-foreground text-xs">
							{pending === 0 ? (
								<>
									<UserRoundCheckIcon
										aria-hidden="true"
										className="size-3.5 text-emerald-600 dark:text-emerald-400"
									/>
									Todos han escaneado hoy.
								</>
							) : (
								<>
									<UserRoundXIcon
										aria-hidden="true"
										className="size-3.5"
									/>
									{pending} sin escanear todavía.
								</>
							)}
						</p>
					</>
				)}
			</CardContent>
		</DashboardCard>
	);
}
