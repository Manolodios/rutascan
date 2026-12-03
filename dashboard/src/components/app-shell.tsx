import { cn } from "@/lib/utils";
import { SidebarInset, SidebarProvider } from "@/components/ui/sidebar";
import { AppHeader } from "@/components/app-header";
import { AppSidebar } from "@/components/app-sidebar";
import { DashboardProvider } from "@/lib/use-dashboard";

export function AppShell({ children }: { children: React.ReactNode }) {
	return (
		<DashboardProvider>
			<SidebarProvider className={cn("[--app-wrapper-max-width:80rem]")}>
				<AppSidebar />
				<SidebarInset>
					<AppHeader />
					<div
						className={cn(
							"relative flex flex-1 flex-col p-4 md:p-6",
							"mx-auto w-full max-w-(--app-wrapper-max-width)",
							"before:pointer-events-none before:absolute before:inset-x-0 before:top-0 before:h-56 before:bg-[radial-gradient(80%_100%_at_50%_0%,rgba(220,38,38,0.07),transparent_70%)] before:content-['']"
						)}
					>
						{children}
					</div>
				</SidebarInset>
			</SidebarProvider>
		</DashboardProvider>
	);
}
