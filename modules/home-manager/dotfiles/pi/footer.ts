// Readable footer: replaces pi's built-in statistics line with plain English
// labels. The directory line and the extension status line (magpie,
// background tasks, ...) are kept as pi renders them.
//
//   ~/…/sanofi (main)
//   context 8.7% of 1.0M · in 28 · out 14k · cache read 623k · cache write 66k · $0.420      auto/claude-haiku-5-5 · thinking high
//   magpie Claude Haiku 5.5
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";

interface Usage {
	input?: number;
	output?: number;
	cacheRead?: number;
	cacheWrite?: number;
	cost?: { total?: number };
}

interface Totals {
	input: number;
	output: number;
	cacheRead: number;
	cacheWrite: number;
	cost: number;
}

/** Compact number: 28, 9.5k, 14k, 623k, 1.0M. */
function short(n: number): string {
	if (n < 1000) return `${n}`;
	if (n < 10_000) return `${(n / 1000).toFixed(1)}k`;
	if (n < 1_000_000) return `${Math.round(n / 1000)}k`;
	if (n < 10_000_000) return `${(n / 1_000_000).toFixed(1)}M`;
	return `${Math.round(n / 1_000_000)}M`;
}

function cwdForFooter(cwd: string): string {
	const home = process.env.HOME || process.env.USERPROFILE;
	if (home && (cwd === home || cwd.startsWith(`${home}/`))) return `~${cwd.slice(home.length)}`;
	return cwd;
}

/** Sums the whole session's usage, the same way pi's built-in footer does. */
function sumSession(ctx: ExtensionContext): Totals {
	const t: Totals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, cost: 0 };
	const add = (u: Usage | undefined) => {
		if (!u) return;
		t.input += u.input ?? 0;
		t.output += u.output ?? 0;
		t.cacheRead += u.cacheRead ?? 0;
		t.cacheWrite += u.cacheWrite ?? 0;
		t.cost += u.cost?.total ?? 0;
	};
	for (const entry of ctx.sessionManager.getEntries() as any[]) {
		if (entry.type === "usage") {
			add(entry.usage);
		} else if (entry.type === "message" && entry.message.role === "assistant") {
			const u = entry.message.usage as Usage;
			add(u);
		} else if (entry.type === "message" && entry.message.role === "toolResult") {
			add(entry.message.usage);
		} else if ((entry.type === "branch_summary" || entry.type === "compaction") && entry.usage) {
			add(entry.usage);
		}
	}
	return t;
}

export default function (pi: ExtensionAPI): void {
	pi.on("session_start", (_event, ctx) => {
		ctx.ui.setFooter((tui, theme, footerData) => {
			// Re-render when the git branch changes.
			const unsub = footerData.onBranchChange(() => tui.requestRender());

			// Session totals are rescanned only when the session changes, not on every frame.
			let cacheKey = "";
			let totals: Totals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, cost: 0 };

			const renderLines = (width: number): string[] => {
				const sm = ctx.sessionManager;
				const key = `${sm.getSessionId()}:${sm.getLeafId()}:${sm.getEntryCount()}`;
				if (key !== cacheKey) {
					totals = sumSession(ctx);
					cacheKey = key;
				}
				const usage = ctx.getContextUsage();
				const model = ctx.model;
				const lines: string[] = [];

				// Line 1: directory, git branch, session name.
				let pwd = cwdForFooter(sm.getCwd());
				const branch = footerData.getGitBranch();
				if (branch) pwd += ` (${branch})`;
				const name = sm.getSessionName();
				if (name) pwd += ` • ${name}`;
				lines.push(truncateToWidth(theme.fg("dim", pwd), width, theme.fg("dim", "...")));

				// Line 2: context first (the number to watch, so it survives a narrow
				// terminal), then session totals.
				const windowSize = usage?.contextWindow || model?.contextWindow || 0;
				const pct = usage?.percent ?? null;
				const ctxText =
					pct === null ? `context ? of ${short(windowSize)}` : `context ${pct.toFixed(1)}% of ${short(windowSize)}`;
				const ctxColored =
					pct !== null && pct > 90
						? theme.fg("error", ctxText)
						: pct !== null && pct > 70
							? theme.fg("warning", ctxText)
							: theme.fg("dim", ctxText);

				const parts: string[] = [`in ${short(totals.input)}`, `out ${short(totals.output)}`];
				if (totals.cacheRead > 0) parts.push(`cache read ${short(totals.cacheRead)}`);
				if (totals.cacheWrite > 0) parts.push(`cache write ${short(totals.cacheWrite)}`);
				if (totals.cost > 0) parts.push(`$${totals.cost.toFixed(3)}`);

				const stats = ctxColored + theme.fg("dim", ` · ${parts.join(" · ")}`);

				// Model and thinking level, right-aligned when there is room.
				const modelName = model?.id || "no model";
				const thinking = model?.reasoning ? ` · thinking ${ctx.thinkingLevel ?? "off"}` : "";
				const modelText = theme.fg("dim", `${modelName}${thinking}`);

				const statsWidth = visibleWidth(stats);
				const modelWidth = visibleWidth(modelText);
				if (statsWidth + 2 + modelWidth <= width) {
					lines.push(stats + " ".repeat(width - statsWidth - modelWidth) + modelText);
				} else {
					lines.push(truncateToWidth(stats, width, theme.fg("dim", "...")));
					lines.push(truncateToWidth(modelText, width, theme.fg("dim", "...")));
				}

				// Extension statuses on one line, sorted by key as pi does it.
				const statuses = footerData.getExtensionStatuses();
				if (statuses.size > 0) {
					const text = [...statuses.entries()]
						.sort(([a], [b]) => a.localeCompare(b))
						.map(([, value]) => value.replace(/[\r\n\t]/g, " ").replace(/ +/g, " ").trim())
						.join(" ");
					lines.push(truncateToWidth(text, width, theme.fg("dim", "...")));
				}
				return lines;
			};

			return {
				dispose: unsub,
				invalidate() {},
				render(width: number): string[] {
					try {
						return renderLines(width);
					} catch {
						// A replaced session leaves this ctx stale and its getters throw.
						return [];
					}
				},
			};
		});
	});
}
