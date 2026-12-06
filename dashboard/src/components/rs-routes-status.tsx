import { CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { DashboardCard } from "@/components/dashboard-card";
import type { DashboardSummary } from "@/lib/api";
import { CheckCircle2Icon, CircleIcon, Loader2Icon } from "lucide-react";

/**
 * Pieza 1 — Estado de rutas del día.
 * Muestra de un vistazo cuántas rutas hay hoy y en qué estado:
 * planificadas, en ruta y completadas.
 */
export function RsRoutesStatus({ summary }: { summary: DashboardSummary }) {
	const { total, pending, in_progress, completed } = summary.routes;

	const items = [
		{
			label: "Planificadas",
			value: pending,
			icon: <CircleIcon className="size-3.5" aria-hidden="true" />,
			color: "text-muted-foreground",
		},
		{
			label: "En ruta",
			value: in_progress,
			icon: <Loader2Icon className="size-3.5 animate-spin" aria-hidden="true" />,
			color: "text-[#dc2626]",
		},
		{
			label: "Completadas",
			value: completed,
			icon: <CheckCircle2Icon className="size-3.5" aria-hidden="true" />,
			color: "text-emerald-600 dark:text-emerald-400",
		},
	];

	return (
		<DashboardCard className="gap-0">
			<CardHeader className="border-b">
				<CardTitle className="text-base">Rutas de hoy</CardTitle>
				<CardDescription>
					{total === 0
						? "Sin rutas planificadas para hoy."
						: `${total} ruta${total === 1 ? "" : "s"} en total`}
				</CardDescription>
			</CardHeader>
			<CardContent className="flex h-full flex-col justify-center gap-3 px-5 py-4">
				{items.map((item) => (
					<div
						className="flex items-center justify-between gap-3"
						key={item.label}
					>
						<span className="flex items-center gap-2 text-muted-foreground text-xs">
							{item.icon}
							{item.label}
						</span>
						<span className={`font-semibold tabular-nums text-sm ${item.color}`}>
							{item.value}
						</span>
					</div>
				))}
			</CardContent>
		</DashboardCard>
	);
}
