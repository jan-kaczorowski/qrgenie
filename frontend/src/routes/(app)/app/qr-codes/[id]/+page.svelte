<script lang="ts">
	import { onMount } from 'svelte';
	import { page } from '$app/stores';
	import { goto } from '$app/navigation';
	import { qrCodes } from '$api';
	import { ApiError } from '$api';
	import { LIFETIME_LOCK_PRICE } from '$lib/config/plans';
	import { downloadUrl } from '$qr/preview';
	import type { QrCode, Analytics } from '$types';
	import QrPreview from '$components/app/QrPreview.svelte';
	import StatusTag from '$components/app/StatusTag.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import {
		ArrowLeft,
		Download,
		Pause,
		Play,
		Trash2,
		ArrowRight,
		Lock,
		ExternalLink,
		ChevronDown,
		Loader,
		Save,
		Activity,
		Globe,
		Smartphone,
		Monitor,
		Tablet
	} from '@lucide/svelte';

	let code: QrCode | null = $state(null);
	let codeAnalytics: Analytics | null = $state(null);
	let loading = $state(true);
	let saving = $state(false);
	let toggling = $state(false);
	let error = $state('');
	let actionError = $state('');

	let newDest = $state('');
	let openDl = $state(false);

	let id = $derived($page.params.id ?? '');

	onMount(async () => {
		try {
			const [codeData, analyticsData] = await Promise.all([
				qrCodes.get(id),
				qrCodes.analytics(id).catch(() => null)
			]);
			code = codeData;
			codeAnalytics = analyticsData;
			newDest = code.destination ?? '';
		} catch (e) {
			error = e instanceof ApiError ? e.message : 'Failed to load code';
		} finally {
			loading = false;
		}
	});

	async function saveDestination() {
		if (!code) return;
		saving = true;
		actionError = '';
		try {
			const updated = await qrCodes.update(code.id, { destination: newDest });
			code = updated;
			newDest = updated.destination ?? '';
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			saving = false;
		}
	}

	async function togglePause() {
		if (!code) return;
		toggling = true;
		actionError = '';
		try {
			const updated =
				code.status === 'paused' ? await qrCodes.unpause(code.id) : await qrCodes.pause(code.id);
			code = updated;
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Toggle failed';
		} finally {
			toggling = false;
		}
	}

	async function doDelete() {
		if (!code || !confirm(`Delete "${code.name}"? This cannot be undone.`)) return;
		try {
			await qrCodes.destroy(code.id);
			goto('/app/qr-codes');
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Delete failed';
		}
	}

	function dlUrl(fmt: 'png' | 'svg' | 'pdf') {
		if (!code) return '#';
		return downloadUrl(fmt, {
			data: code.encoded_value || ' ',
			style: code.design?.style ?? 'square',
			fg: code.design?.fg ?? 'gradient',
			logo: code.design?.logo ?? false,
			frame: code.design?.frame_label
		});
	}

	function fmtDate(d: string) {
		return new Date(d).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
	}
	function fmtTime(d: string) {
		return new Date(d).toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });
	}

	function deviceIcon(t: string) {
		if (t === 'mobile') return Smartphone;
		if (t === 'tablet') return Tablet;
		return Monitor;
	}
</script>

<svelte:window onclick={() => (openDl = false)} />

<div class="app-topbar">
	<div style="display:flex;align-items:center;gap:14px">
		<a href="/app/qr-codes" class="back-btn">
			<ArrowLeft size={18} />
		</a>
		{#if code}
			<div>
				<h1 class="page-title">{code.name}</h1>
				<div class="page-sub" style="display:flex;align-items:center;gap:8px">
					<span>{code.qr_type}</span>
					<span>·</span>
					<StatusTag mode={code.mode} status={code.status} />
				</div>
			</div>
		{:else}
			<div class="skeleton-title"></div>
		{/if}
	</div>
	{#if code}
		<div style="display:flex;gap:8px;align-items:center">
			{#if code.mode === 'dynamic'}
				<button class="btn btn-secondary btn-sm" onclick={togglePause} disabled={toggling}>
					{#if toggling}
						<Loader size={14} class="spin" />
					{:else if code.status === 'paused'}
						<Play size={14} />
						Unpause
					{:else}
						<Pause size={14} />
						Pause
					{/if}
				</button>
			{/if}
			<div class="dl-wrap" onclick={(e) => e.stopPropagation()}>
				<button class="btn btn-gradient btn-sm" onclick={() => (openDl = !openDl)}>
					<Download size={14} />
					Download
					<ChevronDown size={12} />
				</button>
				{#if openDl}
					<div class="dl-pop">
						<a href={dlUrl('png')} download class="dl-pop__item">PNG</a>
						<a href={dlUrl('svg')} download class="dl-pop__item">SVG</a>
						<a href={dlUrl('pdf')} download class="dl-pop__item">PDF (print-ready)</a>
					</div>
				{/if}
			</div>
			<button class="icon-btn icon-btn--danger" onclick={doDelete} title="Delete">
				<Trash2 size={16} />
			</button>
		</div>
	{/if}
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}
{#if actionError}
	<ErrorAlert message={actionError} onclose={() => (actionError = '')} />
{/if}

{#if loading}
	<div class="detail-grid">
		<div class="skeleton-card"></div>
		<div class="skeleton-card"></div>
	</div>
{:else if code}
	<div class="detail-grid">
		<!-- Left column -->
		<div class="detail-left">
			<!-- QR preview card -->
			<div class="app-card code-preview-card">
				<div class="code-preview__qr">
					<QrPreview
						data={code.encoded_value || ' '}
						style={code.design?.style ?? 'square'}
						fg={code.design?.fg ?? 'gradient'}
						logo={code.design?.logo ?? false}
						size={220}
					/>
					{#if code.design?.frame_label}
						<div class="code-preview__label">{code.design.frame_label}</div>
					{/if}
				</div>
				<div class="code-preview__stats">
					<div class="code-stat">
						<div class="code-stat__val">{code.scan_count.toLocaleString()}</div>
						<div class="code-stat__lbl">Total scans</div>
					</div>
					<div class="code-stat">
						<div class="code-stat__val">{fmtDate(code.created_at)}</div>
						<div class="code-stat__lbl">Created</div>
					</div>
					{#if code.last_scan_at}
						<div class="code-stat">
							<div class="code-stat__val">{fmtDate(code.last_scan_at)}</div>
							<div class="code-stat__lbl">Last scan</div>
						</div>
					{/if}
				</div>
				{#if code.mode === 'dynamic' && code.short_url}
					<div class="code-preview__url">
						<span class="code-preview__url-label">Short URL</span>
						<a href={code.short_url} target="_blank" rel="noopener" class="code-preview__url-val">
							{code.short_url}
							<ExternalLink size={12} />
						</a>
					</div>
				{/if}
			</div>

			<!-- Lifetime redirect lock CTA (dynamic only) -->
			{#if code.mode === 'dynamic'}
				<div class="lock-card" class:is-locked={code.redirect_locked}>
					{#if code.redirect_locked}
						<div class="lock-card__ic"><Lock size={24} /></div>
						<h4>Redirect locked forever</h4>
						<p>This code is covered by our Lifetime Redirect Lock. It will keep working even if you cancel your subscription.</p>
					{:else}
						<div class="lock-card__ic"><Lock size={24} /></div>
						<h4>Lifetime Redirect Lock</h4>
						<p>Guarantee this code keeps redirecting forever — even if you cancel. A one-time add-on per code.</p>
						<div class="lock-card__price">
							<b>{LIFETIME_LOCK_PRICE}</b>
							<span>one-time per code</span>
						</div>
						<button class="btn btn-on-dark btn-sm" style="width:100%">
							Lock this code forever
						</button>
					{/if}
				</div>
			{/if}
		</div>

		<!-- Right column -->
		<div class="detail-right">
			<!-- Edit destination (dynamic only) -->
			{#if code.mode === 'dynamic'}
				<div class="app-card editcard">
					<div class="editcard__top">
						<div class="editcard__qr">
							<QrPreview
								data={code.encoded_value || ' '}
								style={code.design?.style ?? 'square'}
								fg={code.design?.fg ?? 'gradient'}
								size={64}
							/>
						</div>
						<div class="editcard__meta">
							<div class="editcard__name">
								{code.name}
								<StatusTag mode={code.mode} status={code.status} />
							</div>
							<div class="editcard__sub">
								{code.short_url}
							</div>
						</div>
					</div>

					<div class="redirect-row">
						<div class="redirect-label">
							<span>Update destination</span>
							<span>{(code.redirect_histories?.length ?? 0)} changes</span>
						</div>
						{#if code.destination && code.destination !== newDest}
							<div class="redirect-old">{code.destination}</div>
							<div class="redirect-arrow">
								<ArrowRight size={14} />
							</div>
							<div class="redirect-new">
								<span>{newDest}</span>
							</div>
						{:else}
							<input
								class="field__input"
								type="url"
								placeholder="https://new-destination.com"
								value={newDest}
								oninput={(e) => (newDest = e.currentTarget.value)}
							/>
						{/if}
					</div>

					{#if newDest !== code.destination}
						<div class="editcard__foot" style="justify-content:space-between;margin-top:14px">
							<div style="display:flex;align-items:center;gap:7px">
								<Activity size={14} class="ic" style="color:var(--success)" />
								<span>Redirect will update instantly</span>
							</div>
							<button
								class="btn btn-gradient btn-sm"
								onclick={saveDestination}
								disabled={saving || !newDest.trim()}
							>
								{#if saving}
									<Loader size={14} class="spin" />
									Saving…
								{:else}
									<Save size={14} />
									Update destination
								{/if}
							</button>
						</div>
					{/if}
				</div>

				<!-- Redirect history timeline -->
				{#if code.redirect_histories && code.redirect_histories.length > 0}
					<div class="app-card history-card">
						<div class="history-card__head">Redirect history</div>
						<div class="history-timeline">
							{#each [...code.redirect_histories].reverse() as hist}
								<div class="hist-item">
									<div class="hist-item__dot"></div>
									<div class="hist-item__body">
										<div class="hist-item__date">
											{fmtDate(hist.created_at)} at {fmtTime(hist.created_at)}
										</div>
										{#if hist.from_value}
											<div class="hist-item__from">{hist.from_value}</div>
											<ArrowRight size={12} class="hist-arrow" />
										{/if}
										<div class="hist-item__to">{hist.to_value}</div>
									</div>
								</div>
							{/each}
						</div>
					</div>
				{/if}
			{/if}

			<!-- Per-code analytics mini dash -->
			{#if codeAnalytics}
				<div class="app-card analytics-card">
					<div class="analytics-card__head">
						<Activity size={16} />
						Scan analytics
					</div>

					<!-- KPIs -->
					<div class="analytics-kpis">
						<div class="kpi">
							<div class="kpi__v">{codeAnalytics.totals.scans.toLocaleString()}</div>
							<div class="kpi__l">Total scans</div>
						</div>
						<div class="kpi">
							<div class="kpi__v">{codeAnalytics.totals.unique_scans.toLocaleString()}</div>
							<div class="kpi__l">Unique</div>
						</div>
						<div class="kpi">
							<div class="kpi__v">{codeAnalytics.totals.mobile_pct}%</div>
							<div class="kpi__l">Mobile</div>
						</div>
					</div>

					<!-- Bar chart -->
					{#if codeAnalytics.series.length > 0}
						<div class="chart" style="margin-top:16px">
							{#each codeAnalytics.series as bar}
								{@const max = Math.max(...codeAnalytics.series.map((s) => s.scans), 1)}
								<div
									class="chart__bar"
									style="height: {Math.max((bar.scans / max) * 100, 4)}%"
									title="{bar.date}: {bar.scans}"
								></div>
							{/each}
						</div>
						<div class="chart-x">
							{#each codeAnalytics!.series.filter((_: unknown, i: number) => i % Math.ceil(codeAnalytics!.series.length / 6) === 0) as s}
								<span>{s.date.slice(5)}</span>
							{/each}
						</div>
					{/if}

					<!-- Top countries -->
					{#if codeAnalytics.top_countries.length > 0}
						<div style="margin-top:18px">
							<div class="analytics-section-title">
								<Globe size={13} />
								Top countries
							</div>
							{#each codeAnalytics.top_countries.slice(0, 5) as country}
								<div class="geo-row">
									<div class="geo-row__n">{country.name}</div>
									<div class="geo-row__track">
										<div class="geo-row__fill" style="width:{country.pct}%"></div>
									</div>
									<div class="geo-row__v">{country.scans}</div>
								</div>
							{/each}
						</div>
					{/if}

					<!-- Devices -->
					{#if codeAnalytics.devices.length > 0}
						<div style="margin-top:18px">
							<div class="analytics-section-title">Devices</div>
							<div class="devices-row">
								{#each codeAnalytics.devices as d}
									{@const Icon = deviceIcon(d.type)}
									<div class="device-chip">
										<Icon size={16} />
										<span>{d.type}</span>
										<strong>{d.pct}%</strong>
									</div>
								{/each}
							</div>
						</div>
					{/if}
				</div>
			{/if}
		</div>
	</div>
{/if}

<style>
	.page-title {
		font-size: 22px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.015em;
		margin: 0;
	}
	.page-sub {
		font-size: 13px;
		color: var(--fg-3);
		margin: 3px 0 0;
	}
	.back-btn {
		display: flex;
		align-items: center;
		justify-content: center;
		width: 36px;
		height: 36px;
		border-radius: var(--r-md);
		border: 1px solid var(--border-default);
		background: #fff;
		color: var(--fg-2);
		text-decoration: none;
		transition: all 120ms;
	}
	.back-btn:hover {
		background: var(--bg-sunken);
		color: var(--ink);
	}

	.skeleton-title {
		width: 200px;
		height: 28px;
		border-radius: var(--r-sm);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	.skeleton-card {
		height: 300px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.detail-grid {
		display: grid;
		grid-template-columns: 320px 1fr;
		gap: 24px;
		align-items: start;
	}
	.detail-left, .detail-right {
		display: flex;
		flex-direction: column;
		gap: 20px;
	}

	.code-preview-card {
		padding: 24px;
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 20px;
	}
	.code-preview__qr {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 10px;
	}
	.code-preview__label {
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.14em;
		text-transform: uppercase;
		color: var(--fg-3);
	}
	.code-preview__stats {
		display: flex;
		gap: 20px;
		width: 100%;
		justify-content: center;
		flex-wrap: wrap;
	}
	.code-stat {
		text-align: center;
	}
	.code-stat__val {
		font-size: 16px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
	}
	.code-stat__lbl {
		font-size: 11px;
		color: var(--fg-3);
		margin-top: 2px;
	}
	.code-preview__url {
		display: flex;
		flex-direction: column;
		gap: 4px;
		width: 100%;
		padding-top: 16px;
		border-top: 1px solid var(--border-subtle);
	}
	.code-preview__url-label {
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
	}
	.code-preview__url-val {
		font-size: 13px;
		font-family: var(--font-mono);
		color: var(--accent);
		text-decoration: none;
		display: flex;
		align-items: center;
		gap: 4px;
		word-break: break-all;
	}
	.code-preview__url-val:hover {
		text-decoration: underline;
	}

	/* Lock card on dark background */
	:global(.lock-card) {
		background: var(--bg-inverse);
		border-radius: var(--r-xl);
	}
	:global(.lock-card.is-locked) {
		background: linear-gradient(135deg, #0a1224, #111b30);
	}

	/* Editcard extension */
	.editcard {
		padding: 22px;
	}

	/* History card */
	.history-card {
		padding: 22px;
	}
	.history-card__head {
		font-size: 14px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
		margin-bottom: 16px;
	}
	.history-timeline {
		display: flex;
		flex-direction: column;
		gap: 0;
	}
	.hist-item {
		display: flex;
		gap: 14px;
		align-items: flex-start;
		padding: 10px 0;
		border-bottom: 1px solid var(--border-subtle);
		position: relative;
	}
	.hist-item:last-child {
		border-bottom: none;
	}
	.hist-item__dot {
		width: 8px;
		height: 8px;
		border-radius: 50%;
		background: var(--accent);
		flex-shrink: 0;
		margin-top: 5px;
	}
	.hist-item__body {
		flex: 1;
		min-width: 0;
	}
	.hist-item__date {
		font-size: 11px;
		color: var(--fg-4);
		margin-bottom: 4px;
	}
	.hist-item__from {
		font-size: 12px;
		font-family: var(--font-mono);
		color: var(--fg-4);
		text-decoration: line-through;
		word-break: break-all;
	}
	.hist-item__to {
		font-size: 12px;
		font-family: var(--font-mono);
		color: var(--accent);
		word-break: break-all;
		margin-top: 3px;
	}
	:global(.hist-arrow) {
		color: var(--fg-4);
		margin: 2px 0;
	}

	/* Analytics card */
	.analytics-card {
		padding: 22px;
	}
	.analytics-card__head {
		display: flex;
		align-items: center;
		gap: 8px;
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
		margin-bottom: 18px;
		letter-spacing: -0.01em;
	}
	.analytics-kpis {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 12px;
		margin-bottom: 8px;
	}
	.analytics-section-title {
		display: flex;
		align-items: center;
		gap: 6px;
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
		margin-bottom: 10px;
	}
	.devices-row {
		display: flex;
		gap: 10px;
		flex-wrap: wrap;
	}
	.device-chip {
		display: flex;
		align-items: center;
		gap: 6px;
		padding: 8px 12px;
		border-radius: var(--r-md);
		background: var(--bg-sunken);
		font-size: 13px;
		color: var(--fg-2);
	}
	.device-chip strong {
		color: var(--ink);
		font-weight: 600;
	}

	.dl-wrap {
		position: relative;
	}
	.dl-pop {
		position: absolute;
		top: calc(100% + 4px);
		right: 0;
		background: #fff;
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		box-shadow: var(--shadow-md);
		z-index: 50;
		min-width: 140px;
		overflow: hidden;
	}
	.dl-pop__item {
		display: block;
		padding: 9px 14px;
		font-size: 13px;
		font-weight: 500;
		color: var(--fg-1);
		text-decoration: none;
	}
	.dl-pop__item:hover {
		background: var(--bg-sunken);
	}

	.icon-btn {
		display: flex;
		align-items: center;
		padding: 8px;
		border: none;
		background: none;
		border-radius: var(--r-sm);
		cursor: pointer;
		color: var(--fg-3);
		transition: all 120ms;
	}
	.icon-btn:hover {
		background: var(--bg-muted);
		color: var(--ink);
	}
	.icon-btn--danger:hover {
		background: var(--danger-subtle);
		color: var(--danger);
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}

	@media (max-width: 900px) {
		.detail-grid {
			grid-template-columns: 1fr;
		}
	}
</style>
