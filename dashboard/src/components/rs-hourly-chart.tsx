import { CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { DashboardCard } from "@/components/dashboard-card";
import type { DashboardSummary } from "@/lib/api";

/**
 * Pieza 3 — Ritmo de la jornada.
 * Barras por hora local (entregas en verde, rechazos en rojo) para ver a qué
 * hora se concentra el trabajo y detectar caídas durante el día.
 */
export function RsHourlyChart({ summary }: { summary: DashboardSummary }) {
	const rows = summary.hourly ?? [];
	const activeHours = rows.filter((row) => row.DELIVER + row.REJECT > 0);
	const firstActive = activeHours[0]?.hour ?? 6;
	const lastActive = activeHours[activeHours.length - 1]?.hour ?? 22;
	const start = Math.min(6, firstActive);
	const end = Math.max(22, lastActive);
	const window = rows.filter((row) => row.hour >= start && row.hour <= end);
	const max = Math.max(1, ...window.map((row) => row.DELIVER + row.REJECT));
	const delivered = window.reduce((total, row) => total + row.DELIVER, 0);
	const rejected = window.reduce((total, row) => total + row.REJECT, 0);

	return (
		<DashboardCard className="gap-0 md:col-span-2 lg:col-span-4">
			<CardHeader className="border-b">
				<CardTitle className="text-base">Ritmo de la jornada</CardTitle>
				<CardDescription>
					{delivered + rejected === 0
						? "Todavía no hay escaneos hoy."
						: `${delivered} entregas · ${rejected} rechazos · por hora local`}
				</CardDescription>
			</CardHeader>
			<CardContent className="px-5 py-4">
				<div
					aria-label={`Entregas y rechazos por hora, de ${start}:00 a ${end}:00`}
					className="flex h-28 items-end gap-1"
					role="img"
				>
					{window.map((row) => {
						const total = row.DELIVER + row.REJECT;
						const height =
							total === 0 ? 2 : Math.max(6, Math.round((total / max) * 100));
						return (
							<div
								className="flex h-full flex-1 items-end"
								key={row.hour}
								title={`${row.hour}:00 — ${row.DELIVER} entregas, ${row.REJECT} rechazos`}
							>
								{total === 0 ? (
									<div className="h-0.5 w-full rounded-full bg-muted" />
								) : (
									<div
										className="flex w-full flex-col justify-end gap-px"
										style={{ height: `${height}%` }}
									>
										{row.REJECT > 0 ? (
											<div
												className="w-full rounded-t-sm bg-destructive/80"
												style={{ flex: row.REJECT }}
											/>
										) : null}
										{row.DELIVER > 0 ? (
											<div
												className="w-full rounded-t-sm bg-emerald-500/80"
												style={{ flex: row.DELIVER }}
											/>
										) : null}
									</div>
								)}
							</div>
						);
					})}
				</div>
				<div className="mt-1 flex gap-1 text-[10px] text-muted-foreground tabular-nums">
					{window.map((row) => (
						<span className="flex-1 text-center" key={row.hour}>
							{row.hour % 3 === 0 ? `${row.hour}:00` : ""}
						</span>
					))}
				</div>
				<div className="mt-2 flex items-center gap-4 text-muted-foreground text-xs">
					<span className="flex items-center gap-1.5">
						<span className="size-2 rounded-full bg-emerald-500" />
						Entregas
					</span>
					<span className="flex items-center gap-1.5">
						<span className="size-2 rounded-full bg-destructive" />
						Rechazos
					</span>
				</div>
			</CardContent>
		</DashboardCard>
	);
}
