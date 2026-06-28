<script lang="ts">
	import { onMount } from 'svelte';
	import { analytics, getToken } from '$api';
	import { ApiError } from '$api';
	import type { Analytics } from '$types';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import { m } from '$lib/paraglide/messages';
	import { formatNumber } from '$utils/format';
	import {
		Download,
		Globe,
		Smartphone,
		Monitor,
		Tablet,
		BarChart2,
		Loader
	} from '@lucide/svelte';

	type Range = '7d' | '14d' | '30d' | '90d';
	const RANGES: { v: Range; l: () => string }[] = [
		{ v: '7d', l: () => m.analytics_range_7d() },
		{ v: '14d', l: () => m.analytics_range_14d() },
		{ v: '30d', l: () => m.analytics_range_30d() },
		{ v: '90d', l: () => m.analytics_range_90d() }
	];

	let range: Range = $state('14d');
	let data: Analytics | null = $state(null);
	let loading = $state(true);
	let error = $state('');

	async function load(r: Range) {
		loading = true;
		error = '';
		try {
			data = await analytics.overview(r);
		} catch (e) {
			error = e instanceof ApiError ? e.message : 'Failed to load analytics';
		} finally {
			loading = false;
		}
	}

	onMount(() => load(range));

	$effect(() => {
		load(range);
	});

	function deviceIcon(t: string) {
		if (t === 'mobile') return Smartphone;
		if (t === 'tablet') return Tablet;
		return Monitor;
	}

	async function exportCsv() {
		const res = await fetch(`/api/v1/analytics.csv?range=${range}`, {
			headers: { Authorization: `Bearer ${getToken()}` }
		});
		if (!res.ok) return;
		const blob = await res.blob();
		const url = URL.createObjectURL(blob);
		const a = document.createElement('a');
		a.href = url;
		a.download = `qr-genie-analytics-${range}.csv`;
		document.body.appendChild(a);
		a.click();
		a.remove();
		URL.revokeObjectURL(url);
	}

	function getMaxBar(): number {
		if (data) return Math.max(...(data as Analytics).series.map((s: { scans: number }) => s.scans), 1);
		return 1;
	}
	let maxBar = $derived(getMaxBar());
</script>

<svelte:head>
	<title>{m.analytics_head_title()}</title>
</svelte:head>

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.analytics_page_title()}</h1>
		<p class="page-sub">{m.analytics_page_sub()}</p>
	</div>
	<div style="display:flex;gap:10px;align-items:center">
		<div class="range-tabs">
			{#each RANGES as r}
				<button
					class="range-tab"
					class:is-active={range === r.v}
					onclick={() => (range = r.v)}
				>
					{r.l()}
				</button>
			{/each}
		</div>
		<button class="btn btn-secondary btn-sm" onclick={exportCsv}>
			<Download size={14} />
			{m.analytics_export_csv()}
		</button>
	</div>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}

{#if loading}
	<div class="analytics-skeleton">
		<div class="skeleton-kpis">
			{#each Array(3) as _}
				<div class="skeleton-kpi"></div>
			{/each}
		</div>
		<div class="skeleton-chart"></div>
	</div>
{:else if data}
	<div class="dash">
		<!-- Mac-style title bar -->
		<div class="dash__bar">
			<span class="dash__dot"></span>
			<span class="dash__dot"></span>
			<span class="dash__dot"></span>
			<span class="dash__title">{m.analytics_bar_title({ range })}</span>
		</div>

		<div class="dash__body">
			<!-- KPIs -->
			<div class="dash__kpis">
				<div class="kpi">
					<div class="kpi__v">{formatNumber(data.totals.scans)}</div>
					<div class="kpi__l">{m.analytics_kpi_total_scans()}</div>
					<div class="kpi__d">{m.analytics_kpi_total_scans_sub()}</div>
				</div>
				<div class="kpi">
					<div class="kpi__v">{formatNumber(data.totals.unique_scans)}</div>
					<div class="kpi__l">{m.analytics_kpi_unique()}</div>
				</div>
				<div class="kpi">
					<div class="kpi__v">{data.totals.mobile_pct}%</div>
					<div class="kpi__l">{m.analytics_kpi_mobile()}</div>
					<div class="kpi__d">{m.analytics_kpi_mobile_sub()}</div>
				</div>
			</div>

			<!-- Scans over time chart -->
			{#if data.series.length > 0}
				<div class="chart-section">
					<div class="chart-title">{m.analytics_section_time()}</div>
					<div class="chart">
						{#each data.series as bar}
							<div
								class="chart__bar"
								style="height: {Math.max((bar.scans / maxBar) * 100, 2)}%"
								title={m.analytics_bar_tooltip({ date: bar.date, count: bar.scans })}
							></div>
						{/each}
					</div>
					<div class="chart-x">
						{#each data.series.filter((_: unknown, i: number) => i % Math.ceil(data!.series.length / 7) === 0) as s}
							<span>{s.date.slice(5)}</span>
						{/each}
					</div>
				</div>
			{/if}

			<div class="dash__split">
				<!-- Top countries -->
				<div>
					<div class="split-section-title">
						<Globe size={14} />
						{m.analytics_section_countries()}
					</div>
					{#if data.top_countries.length > 0}
						{#each data.top_countries.slice(0, 6) as country}
							<div class="geo-row">
								<div class="geo-row__n">{country.name}</div>
								<div class="geo-row__track">
									<div class="geo-row__fill" style="width:{country.pct}%"></div>
								</div>
								<div class="geo-row__v">{country.scans}</div>
							</div>
						{/each}
					{:else}
						<p style="font-size:13px;color:var(--fg-4);margin:8px 0 0">{m.analytics_empty_geo()}</p>
					{/if}
				</div>

				<!-- Devices -->
				<div>
					<div class="split-section-title">{m.analytics_section_devices()}</div>
					{#if data.devices.length > 0}
						<div class="donut-wrap">
							<svg class="donut-svg" viewBox="0 0 60 60">
								{#each (() => {
									const colors = ['#0176E4', '#01B5B1', '#00D292'];
									let offset = 0;
									return data.devices.map((d, i) => {
										const pct = d.pct / 100;
										const stroke = pct * 2 * Math.PI * 22;
										const gap = (1 - pct) * 2 * Math.PI * 22;
										const piece = { d, color: colors[i % colors.length], stroke, gap, offset };
										offset += stroke + gap / (data!.devices.length) * 0;
										return piece;
									});
								})() as piece}
									<circle
										cx="30" cy="30" r="22"
										fill="none"
										stroke={piece.color}
										stroke-width="8"
										stroke-dasharray="{piece.stroke} {piece.gap}"
										stroke-dashoffset="-{piece.offset}"
										transform="rotate(-90 30 30)"
										opacity="0.9"
									/>
								{/each}
							</svg>
							<div class="donut-legend">
								{#each data.devices as d, i}
									{@const Icon = deviceIcon(d.type)}
									<div class="donut-legend__i">
										<div class="donut-legend__d" style="background:{['#0176E4','#01B5B1','#00D292'][i % 3]}"></div>
										<Icon size={12} />
										{d.type} {d.pct}%
									</div>
								{/each}
							</div>
						</div>
					{:else}
						<p style="font-size:13px;color:var(--fg-4);margin:8px 0 0">{m.analytics_empty_device()}</p>
					{/if}
				</div>
			</div>

			<!-- Top codes & campaigns -->
			<div class="dash__split" style="margin-top:22px;padding-top:20px;border-top:1px solid var(--border-subtle)">
				<div>
					<div class="split-section-title">{m.analytics_section_top_codes()}</div>
					{#if data.top_codes.length > 0}
						{#each data.top_codes.slice(0, 5) as code}
							<div class="rank-row">
								<a href="/app/qr-codes/{code.id}" class="rank-row__name">{code.name}</a>
								<div class="rank-row__val">{formatNumber(code.scans)}</div>
							</div>
						{/each}
					{:else}
						<p style="font-size:13px;color:var(--fg-4);margin:8px 0 0">{m.analytics_empty_codes()}</p>
					{/if}
				</div>
				<div>
					<div class="split-section-title">{m.analytics_section_campaigns()}</div>
					{#if data.campaigns.length > 0}
						{#each data.campaigns.slice(0, 5) as camp}
							<div class="rank-row">
								<div class="rank-row__name">{camp.name}</div>
								<div class="rank-row__val">{formatNumber(camp.scans)}</div>
							</div>
						{/each}
					{:else}
						<p style="font-size:13px;color:var(--fg-4);margin:8px 0 0">{m.analytics_empty_campaigns()}</p>
					{/if}
				</div>
			</div>
		</div>
	</div>
{:else}
	<div class="app-card" style="padding:40px;text-align:center;color:var(--fg-3)">
		{m.analytics_empty_period()}
	</div>
{/if}

<style>
	.page-title {
		font-size: 24px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.015em;
		margin: 0;
	}
	.page-sub {
		font-size: 14px;
		color: var(--fg-3);
		margin: 4px 0 0;
	}

	.range-tabs {
		display: flex;
		background: var(--bg-sunken);
		border: 1px solid var(--border-default);
		border-radius: var(--r-pill);
		padding: 3px;
		gap: 2px;
	}
	.range-tab {
		font-size: 13px;
		font-weight: 500;
		padding: 7px 14px;
		border-radius: var(--r-pill);
		border: none;
		background: none;
		color: var(--fg-3);
		cursor: pointer;
		transition: all 140ms;
	}
	.range-tab.is-active {
		background: #fff;
		color: var(--ink);
		box-shadow: var(--shadow-xs);
	}

	.analytics-skeleton {
		display: flex;
		flex-direction: column;
		gap: 16px;
	}
	.skeleton-kpis {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 14px;
	}
	.skeleton-kpi {
		height: 80px;
		border-radius: var(--r-md);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	.skeleton-chart {
		height: 180px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.chart-section {
		margin-bottom: 8px;
	}
	.chart-title {
		font-size: 12px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
		margin-bottom: 10px;
	}

	.split-section-title {
		display: flex;
		align-items: center;
		gap: 7px;
		font-size: 12px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
		margin-bottom: 12px;
	}

	.donut-svg {
		width: 64px;
		height: 64px;
		flex-shrink: 0;
	}

	.rank-row {
		display: flex;
		align-items: center;
		justify-content: space-between;
		padding: 8px 0;
		border-bottom: 1px solid var(--border-subtle);
	}
	.rank-row:last-child {
		border-bottom: none;
	}
	.rank-row__name {
		font-size: 13px;
		color: var(--fg-1);
		text-decoration: none;
	}
	.rank-row__name:hover {
		color: var(--accent);
	}
	.rank-row__val {
		font-size: 13px;
		font-weight: 600;
		color: var(--ink);
	}
</style>
