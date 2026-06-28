<script lang="ts">
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';
	import { authStore } from '$stores/auth.svelte';
	import { qrCodes, analytics } from '$api';
	import { ApiError } from '$api';
	import type { QrCode, Analytics } from '$types';
	import EmptyState from '$components/app/EmptyState.svelte';
	import StatusTag from '$components/app/StatusTag.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import {
		Plus,
		QrCode as QrIcon,
		TrendingUp,
		Zap,
		Calendar,
		ChevronRight,
		Activity
	} from '@lucide/svelte';
	import { m } from '$lib/paraglide/messages';
	import { formatNumber } from '$utils/format';

	let codes: QrCode[] = $state([]);
	let overview: Analytics | null = $state(null);
	let loading = $state(true);
	let error = $state('');

	onMount(async () => {
		try {
			const [codesData, analyticsData] = await Promise.all([
				qrCodes.list({ page: 1 }),
				analytics.overview('7d').catch(() => null)
			]);
			codes = codesData;
			overview = analyticsData;
		} catch (e) {
			error = e instanceof ApiError ? e.message : m.dash_error_load();
		} finally {
			loading = false;
		}
	});

	let totalCodes = $derived(codes.length);
	let totalScans = $derived(getTotalScans());
	let dynamicCount = $derived(codes.filter((c) => c.mode === 'dynamic').length);
	let recentCodes = $derived(codes.slice(0, 6));

	function getTotalScans(): number {
		if (overview) return (overview as Analytics).totals.scans;
		return codes.reduce((a, c) => a + c.scan_count, 0);
	}

	function getWeeklyScans(): string {
		if (overview) return formatNumber((overview as Analytics).series.slice(-7).reduce((a: number, s: { scans: number }) => a + s.scans, 0));
		return '—';
	}

	function qrImageUrl(code: QrCode) {
		const params = new URLSearchParams({
			data: code.encoded_value || ' ',
			style: code.design?.style ?? 'square',
			fg: code.design?.fg ?? 'gradient',
			size: '80'
		});
		return `/api/v1/qr.svg?${params}`;
	}

	function timeAgo(dateStr: string | null) {
		if (!dateStr) return m.dash_time_never();
		const diff = Date.now() - new Date(dateStr).getTime();
		const mins = Math.floor(diff / 60000);
		if (mins < 1) return m.dash_time_just_now();
		if (mins < 60) return m.dash_time_minutes_ago({ mins });
		const hrs = Math.floor(mins / 60);
		if (hrs < 24) return m.dash_time_hours_ago({ hrs });
		return m.dash_time_days_ago({ days: Math.floor(hrs / 24) });
	}

	function greeting() {
		const h = new Date().getHours();
		if (h < 12) return m.dash_greeting_morning();
		if (h < 17) return m.dash_greeting_afternoon();
		return m.dash_greeting_evening();
	}
</script>

<div class="app-topbar">
	<div>
		<div class="dash-greeting">{greeting()}, {authStore.user?.name?.split(' ')[0] ?? 'there'}</div>
		<div class="dash-sub">{m.dash_subtitle()}</div>
	</div>
	<a href="/app/create" class="btn btn-gradient">
		<Plus size={16} />
		{m.dash_create_cta()}
	</a>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}

{#if loading}
	<div class="dash-skeleton">
		{#each Array(4) as _}
			<div class="skeleton-kpi"></div>
		{/each}
	</div>
{:else}
	<!-- KPI row -->
	<div class="dash-kpis">
		<div class="dash-kpi app-card">
			<div class="dash-kpi__icon" style="background: var(--accent-subtle); color: var(--accent)">
				<QrIcon size={20} />
			</div>
			<div class="dash-kpi__val">{totalCodes}</div>
			<div class="dash-kpi__lbl">{m.dash_kpi_total_codes()}</div>
		</div>
		<div class="dash-kpi app-card">
			<div class="dash-kpi__icon" style="background: var(--success-subtle); color: var(--success)">
				<TrendingUp size={20} />
			</div>
			<div class="dash-kpi__val">{formatNumber(totalScans)}</div>
			<div class="dash-kpi__lbl">{m.dash_kpi_total_scans()}</div>
		</div>
		<div class="dash-kpi app-card">
			<div class="dash-kpi__icon" style="background: rgba(1,134,216,0.1); color: var(--brand-sky)">
				<Zap size={20} />
			</div>
			<div class="dash-kpi__val">{dynamicCount}</div>
			<div class="dash-kpi__lbl">{m.dash_kpi_dynamic_codes()}</div>
		</div>
		<div class="dash-kpi app-card">
			<div class="dash-kpi__icon" style="background: var(--warning-subtle); color: var(--warning)">
				<Calendar size={20} />
			</div>
			<div class="dash-kpi__val">
				{getWeeklyScans()}
			</div>
			<div class="dash-kpi__lbl">{m.dash_kpi_weekly_scans()}</div>
		</div>
	</div>

	<!-- Recent codes -->
	<div class="dash-section">
		<div class="dash-section__head">
			<h2 class="dash-section__title">{m.dash_recent_codes_title()}</h2>
			{#if codes.length > 0}
				<a href="/app/qr-codes" class="dash-section__link">
					{m.dash_view_all()} <ChevronRight size={14} />
				</a>
			{/if}
		</div>

		{#if recentCodes.length === 0}
			<div class="app-card">
				<EmptyState
					icon={QrIcon}
					title={m.dash_empty_title()}
					body={m.dash_empty_body()}
					cta={m.dash_empty_cta()}
					href="/app/create"
				/>
			</div>
		{:else}
			<div class="app-card dash-codes">
				{#each recentCodes as code}
					<a href="/app/qr-codes/{code.id}" class="dash-code-row">
						<div class="dash-code__thumb">
							<img
								src={qrImageUrl(code)}
								alt={code.name}
								width="44"
								height="44"
								loading="lazy"
								onerror={(e) => { (e.currentTarget as HTMLImageElement).style.display = 'none'; }}
							/>
						</div>
						<div class="dash-code__info">
							<div class="dash-code__name">{code.name}</div>
							<div class="dash-code__meta">
								<span class="dash-code__type">{code.qr_type}</span>
								<StatusTag mode={code.mode} status={code.status} />
							</div>
						</div>
						<div class="dash-code__scans">
							<Activity size={14} class="ic" />
							{m.dash_scans({ count: code.scan_count })}
						</div>
						<div class="dash-code__time">{timeAgo(code.last_scan_at)}</div>
						<ChevronRight size={16} class="dash-code__arrow" />
					</a>
				{/each}
			</div>
		{/if}
	</div>

	<!-- Analytics mini chart if data available -->
	{#if overview}
		{@const ov = overview as Analytics}
		{#if ov.series.length > 0}
		<div class="dash-section">
			<div class="dash-section__head">
				<h2 class="dash-section__title">{m.dash_activity_title()}</h2>
				<a href="/app/analytics" class="dash-section__link">
					{m.dash_full_analytics()} <ChevronRight size={14} />
				</a>
			</div>
			<div class="app-card" style="padding: 24px">
				<div class="chart">
					{#each ov.series as bar}
						{@const max = Math.max(...ov.series.map((s: { scans: number }) => s.scans), 1)}
						<div
							class="chart__bar"
							style="height: {Math.max((bar.scans / max) * 100, 4)}%"
							title="{bar.date}: {m.dash_scans({ count: bar.scans })}"
						></div>
					{/each}
				</div>
				<div class="chart-x">
					{#each ov.series.filter((_: unknown, i: number) => i % Math.ceil(ov.series.length / 6) === 0) as s}
						<span>{s.date.slice(5)}</span>
					{/each}
				</div>
			</div>
		</div>
		{/if}
	{/if}
{/if}

<style>
	.dash-greeting {
		font-size: 22px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.015em;
	}
	.dash-sub {
		font-size: 14px;
		color: var(--fg-3);
		margin-top: 2px;
	}

	.dash-skeleton {
		display: grid;
		grid-template-columns: repeat(4, 1fr);
		gap: 16px;
		margin-bottom: 32px;
	}
	.skeleton-kpi {
		height: 100px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.dash-kpis {
		display: grid;
		grid-template-columns: repeat(4, 1fr);
		gap: 16px;
		margin-bottom: 32px;
	}
	.dash-kpi {
		padding: 20px;
		display: flex;
		flex-direction: column;
		gap: 10px;
	}
	.dash-kpi__icon {
		width: 40px;
		height: 40px;
		border-radius: var(--r-md);
		display: flex;
		align-items: center;
		justify-content: center;
	}
	.dash-kpi__val {
		font-size: 28px;
		font-weight: 600;
		color: var(--ink);
		font-family: var(--font-display);
		letter-spacing: -0.02em;
		line-height: 1;
	}
	.dash-kpi__lbl {
		font-size: 13px;
		color: var(--fg-3);
	}

	.dash-section {
		margin-bottom: 32px;
	}
	.dash-section__head {
		display: flex;
		align-items: center;
		justify-content: space-between;
		margin-bottom: 14px;
	}
	.dash-section__title {
		font-size: 17px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
		margin: 0;
	}
	.dash-section__link {
		display: flex;
		align-items: center;
		gap: 4px;
		font-size: 13px;
		color: var(--accent);
		font-weight: 500;
		text-decoration: none;
	}
	.dash-section__link:hover {
		text-decoration: underline;
	}

	.dash-codes {
		overflow: hidden;
	}
	.dash-code-row {
		display: flex;
		align-items: center;
		gap: 14px;
		padding: 14px 20px;
		border-bottom: 1px solid var(--border-subtle);
		text-decoration: none;
		color: inherit;
		transition: background 120ms;
	}
	.dash-code-row:last-child {
		border-bottom: none;
	}
	.dash-code-row:hover {
		background: var(--bg-sunken);
	}
	.dash-code__thumb {
		width: 44px;
		height: 44px;
		border-radius: var(--r-sm);
		border: 1px solid var(--border-default);
		background: #fff;
		display: flex;
		align-items: center;
		justify-content: center;
		overflow: hidden;
		flex-shrink: 0;
	}
	.dash-code__thumb img {
		width: 100%;
		height: 100%;
		object-fit: contain;
	}
	.dash-code__info {
		flex: 1;
		min-width: 0;
	}
	.dash-code__name {
		font-size: 14px;
		font-weight: 600;
		color: var(--ink);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.dash-code__meta {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 3px;
	}
	.dash-code__type {
		font-size: 11px;
		color: var(--fg-4);
		text-transform: uppercase;
		letter-spacing: 0.04em;
		font-weight: 600;
	}
	.dash-code__scans {
		display: flex;
		align-items: center;
		gap: 5px;
		font-size: 13px;
		color: var(--fg-2);
		font-weight: 500;
		white-space: nowrap;
	}
	.dash-code__scans :global(.ic) {
		color: var(--fg-3);
	}
	.dash-code__time {
		font-size: 12px;
		color: var(--fg-4);
		white-space: nowrap;
	}
	.dash-code__arrow {
		color: var(--fg-4);
	}
	:global(.dash-code__arrow) {
		color: var(--fg-4);
	}

	@media (max-width: 900px) {
		.dash-kpis {
			grid-template-columns: repeat(2, 1fr);
		}
		.dash-skeleton {
			grid-template-columns: repeat(2, 1fr);
		}
	}
</style>
