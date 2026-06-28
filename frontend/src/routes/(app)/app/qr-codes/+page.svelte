<script lang="ts">
	import { onMount } from 'svelte';
	import { qrCodes, campaigns } from '$api';
	import { ApiError } from '$api';
	import { downloadUrl } from '$qr/preview';
	import type { QrCode, Campaign, QrType } from '$types';
	import StatusTag from '$components/app/StatusTag.svelte';
	import EmptyState from '$components/app/EmptyState.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import {
		Plus,
		QrCode as QrIcon,
		Download,
		Pause,
		Play,
		Copy,
		Trash2,
		Search,
		ChevronDown,
		Loader
	} from '@lucide/svelte';
	import { m } from '$lib/paraglide/messages';
	import { formatNumber } from '$utils/format';

	let codes: QrCode[] = $state([]);
	let campaignList: Campaign[] = $state([]);
	let loading = $state(true);
	let error = $state('');
	let actionError = $state('');

	let filterCampaign = $state('');
	let filterType = $state('');
	let filterMode = $state('');
	let searchQ = $state('');
	let openDownload = $state<string | null>(null);
	let busyIds = $state<Set<string>>(new Set());

	const QR_TYPES: QrType[] = ['url', 'pdf', 'menu', 'vcard', 'wifi', 'whatsapp', 'event', 'links', 'payment', 'text'];

	onMount(async () => {
		try {
			const [codesData, campsData] = await Promise.all([
				qrCodes.list(),
				campaigns.list().catch(() => [] as Campaign[])
			]);
			codes = codesData;
			campaignList = campsData;
		} catch (e) {
			error = e instanceof ApiError ? e.message : m.codes_error_load_failed();
		} finally {
			loading = false;
		}
	});

	let filtered = $derived(
		codes.filter((c) => {
			if (filterCampaign && String(c.campaign_id) !== filterCampaign) return false;
			if (filterType && c.qr_type !== filterType) return false;
			if (filterMode && c.mode !== filterMode) return false;
			if (searchQ && !c.name.toLowerCase().includes(searchQ.toLowerCase())) return false;
			return true;
		})
	);

	function qrSrc(code: QrCode) {
		const p = new URLSearchParams({
			data: code.encoded_value || ' ',
			style: code.design?.style ?? 'square',
			fg: code.design?.fg ?? 'gradient',
			size: '64'
		});
		return `/api/v1/qr.svg?${p}`;
	}

	function dlUrl(format: 'png' | 'svg' | 'pdf', code: QrCode) {
		return downloadUrl(format, {
			data: code.encoded_value || ' ',
			style: code.design?.style ?? 'square',
			fg: code.design?.fg ?? 'gradient',
			logo: code.design?.logo ?? false,
			frame: code.design?.frame_label
		});
	}

	async function doPause(code: QrCode) {
		busyIds = new Set([...busyIds, code.id]);
		try {
			const updated = code.status === 'paused'
				? await qrCodes.unpause(code.id)
				: await qrCodes.pause(code.id);
			codes = codes.map((c) => (c.id === code.id ? updated : c));
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : m.codes_action_error_failed();
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== code.id));
		}
	}

	async function doDuplicate(code: QrCode) {
		busyIds = new Set([...busyIds, code.id]);
		try {
			const copy = await qrCodes.duplicate(code.id);
			codes = [...codes, copy];
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : m.codes_action_error_duplicate_failed();
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== code.id));
		}
	}

	async function doDelete(code: QrCode) {
		if (!confirm(m.codes_confirm_delete({ name: code.name }))) return;
		busyIds = new Set([...busyIds, code.id]);
		try {
			await qrCodes.destroy(code.id);
			codes = codes.filter((c) => c.id !== code.id);
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : m.codes_action_error_delete_failed();
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== code.id));
		}
	}
</script>

<svelte:window onclick={() => (openDownload = null)} />

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.codes_page_title()}</h1>
		<p class="page-sub">{m.codes_page_sub({ count: codes.length })}</p>
	</div>
	<a href="/app/create" class="btn btn-gradient">
		<Plus size={16} />
		{m.codes_new_code()}
	</a>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}
{#if actionError}
	<ErrorAlert message={actionError} onclose={() => (actionError = '')} />
{/if}

<!-- Filters -->
<div class="qr-filters app-card">
	<div class="qr-filters__search">
		<Search size={15} class="qr-filters__search-ic" />
		<input
			class="qr-filters__input"
			type="search"
			placeholder={m.codes_search_placeholder()}
			bind:value={searchQ}
		/>
	</div>
	<select class="qr-filters__sel" bind:value={filterType}>
		<option value="">{m.codes_filter_all_types()}</option>
		{#each QR_TYPES as t}
			<option value={t}>{t}</option>
		{/each}
	</select>
	<select class="qr-filters__sel" bind:value={filterMode}>
		<option value="">{m.codes_filter_all_modes()}</option>
		<option value="static">{m.codes_filter_mode_static()}</option>
		<option value="dynamic">{m.codes_filter_mode_dynamic()}</option>
	</select>
	{#if campaignList.length > 0}
		<select class="qr-filters__sel" bind:value={filterCampaign}>
			<option value="">{m.codes_filter_all_campaigns()}</option>
			{#each campaignList as camp}
				<option value={String(camp.id)}>{camp.name}</option>
			{/each}
		</select>
	{/if}
</div>

{#if loading}
	<div class="codes-skeleton">
		{#each Array(4) as _}
			<div class="skeleton-row"></div>
		{/each}
	</div>
{:else if filtered.length === 0}
	<div class="app-card">
		<EmptyState
			icon={QrIcon}
			title={codes.length === 0 ? m.codes_empty_title_none() : m.codes_empty_title_filtered()}
			body={codes.length === 0
				? m.codes_empty_body_none()
				: m.codes_empty_body_filtered()}
			cta={codes.length === 0 ? m.codes_empty_cta_none() : undefined}
			href={codes.length === 0 ? '/app/create' : undefined}
		/>
	</div>
{:else}
	<div class="app-card codes-table">
		<div class="codes-head">
			<span>{m.codes_col_code()}</span>
			<span>{m.codes_col_type_mode()}</span>
			<span>{m.codes_col_scans()}</span>
			<span>{m.codes_col_status()}</span>
			<span>{m.codes_col_actions()}</span>
		</div>
		{#each filtered as code}
			<div class="codes-row" class:is-busy={busyIds.has(code.id)}>
				<a href="/app/qr-codes/{code.id}" class="codes-row__code">
					<div class="codes-row__thumb">
						<img
							src={qrSrc(code)}
							alt={code.name}
							width="48"
							height="48"
							loading="lazy"
							onerror={(e) => { (e.currentTarget as HTMLImageElement).style.display = 'none'; }}
						/>
					</div>
					<div class="codes-row__meta">
						<div class="codes-row__name">{code.name}</div>
						{#if code.mode === 'dynamic' && code.destination}
							<div class="codes-row__dest">{code.destination}</div>
						{/if}
					</div>
				</a>
				<div class="codes-row__type">
					<span class="type-badge">{code.qr_type}</span>
				</div>
				<div class="codes-row__scans">
					{formatNumber(code.scan_count)}
				</div>
				<div class="codes-row__status">
					<StatusTag mode={code.mode} status={code.status} />
				</div>
				<div class="codes-row__actions" onclick={(e) => e.stopPropagation()}>
					<!-- Download menu -->
					<div class="dl-menu" class:is-open={openDownload === code.id}>
						<button
							class="icon-btn"
							title={m.codes_action_download()}
							onclick={(e) => {
								e.stopPropagation();
								openDownload = openDownload === code.id ? null : code.id;
							}}
						>
							<Download size={16} />
							<ChevronDown size={12} />
						</button>
						{#if openDownload === code.id}
							<div class="dl-menu__pop" onclick={(e) => e.stopPropagation()}>
								<a href={dlUrl('png', code)} download class="dl-menu__item">PNG</a>
								<a href={dlUrl('svg', code)} download class="dl-menu__item">SVG</a>
								<a href={dlUrl('pdf', code)} download class="dl-menu__item">PDF</a>
							</div>
						{/if}
					</div>
					{#if code.mode === 'dynamic'}
						<button
							class="icon-btn"
							title={code.status === 'paused' ? m.codes_action_unpause() : m.codes_action_pause()}
							onclick={() => doPause(code)}
							disabled={busyIds.has(code.id)}
						>
							{#if busyIds.has(code.id)}
								<Loader size={16} class="spin" />
							{:else if code.status === 'paused'}
								<Play size={16} />
							{:else}
								<Pause size={16} />
							{/if}
						</button>
					{/if}
					<button
						class="icon-btn"
						title={m.codes_action_duplicate()}
						onclick={() => doDuplicate(code)}
						disabled={busyIds.has(code.id)}
					>
						<Copy size={16} />
					</button>
					<button
						class="icon-btn icon-btn--danger"
						title={m.codes_action_delete()}
						onclick={() => doDelete(code)}
						disabled={busyIds.has(code.id)}
					>
						<Trash2 size={16} />
					</button>
				</div>
			</div>
		{/each}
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

	.qr-filters {
		display: flex;
		align-items: center;
		gap: 10px;
		padding: 14px 18px;
		margin-bottom: 16px;
		flex-wrap: wrap;
	}
	.qr-filters__search {
		display: flex;
		align-items: center;
		gap: 8px;
		flex: 1;
		min-width: 160px;
		position: relative;
	}
	.qr-filters__search :global(.qr-filters__search-ic) {
		position: absolute;
		left: 10px;
		color: var(--fg-4);
	}
	.qr-filters__input {
		font-family: var(--font-sans);
		font-size: 14px;
		padding: 9px 12px 9px 34px;
		border: 1px solid var(--border-default);
		border-radius: var(--r-sm);
		background: var(--bg-sunken);
		color: var(--ink);
		outline: none;
		width: 100%;
	}
	.qr-filters__input:focus {
		border-color: var(--accent);
		background: #fff;
		box-shadow: 0 0 0 3px var(--accent-subtle-2);
	}
	.qr-filters__sel {
		font-family: var(--font-sans);
		font-size: 13px;
		padding: 9px 12px;
		border: 1px solid var(--border-default);
		border-radius: var(--r-sm);
		background: var(--bg-sunken);
		color: var(--fg-2);
		outline: none;
		cursor: pointer;
	}

	.codes-skeleton {
		display: flex;
		flex-direction: column;
		gap: 2px;
	}
	.skeleton-row {
		height: 68px;
		border-radius: var(--r-md);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.codes-table {
		overflow: hidden;
	}
	.codes-head {
		display: grid;
		grid-template-columns: 1fr 120px 80px 90px 140px;
		gap: 12px;
		padding: 10px 20px;
		border-bottom: 1px solid var(--border-subtle);
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
	}
	.codes-row {
		display: grid;
		grid-template-columns: 1fr 120px 80px 90px 140px;
		gap: 12px;
		padding: 12px 20px;
		border-bottom: 1px solid var(--border-subtle);
		align-items: center;
		transition: background 120ms;
	}
	.codes-row:last-child {
		border-bottom: none;
	}
	.codes-row:hover {
		background: var(--bg-sunken);
	}
	.codes-row.is-busy {
		opacity: 0.6;
		pointer-events: none;
	}
	.codes-row__code {
		display: flex;
		align-items: center;
		gap: 12px;
		text-decoration: none;
		color: inherit;
		min-width: 0;
	}
	.codes-row__thumb {
		width: 48px;
		height: 48px;
		border-radius: var(--r-sm);
		border: 1px solid var(--border-default);
		background: #fff;
		display: flex;
		align-items: center;
		justify-content: center;
		overflow: hidden;
		flex-shrink: 0;
	}
	.codes-row__thumb img {
		width: 100%;
		height: 100%;
	}
	.codes-row__meta {
		min-width: 0;
	}
	.codes-row__name {
		font-size: 14px;
		font-weight: 600;
		color: var(--ink);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.codes-row__dest {
		font-size: 12px;
		color: var(--fg-4);
		font-family: var(--font-mono);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
		margin-top: 2px;
	}
	.type-badge {
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.04em;
		text-transform: uppercase;
		color: var(--fg-3);
		background: var(--bg-muted);
		padding: 3px 8px;
		border-radius: var(--r-pill);
	}
	.codes-row__scans {
		font-size: 14px;
		font-weight: 600;
		color: var(--ink);
	}

	.codes-row__actions {
		display: flex;
		align-items: center;
		gap: 4px;
	}
	.icon-btn {
		display: flex;
		align-items: center;
		gap: 3px;
		padding: 7px;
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
	.icon-btn:disabled {
		opacity: 0.4;
		cursor: not-allowed;
	}

	.dl-menu {
		position: relative;
	}
	.dl-menu__pop {
		position: absolute;
		top: calc(100% + 4px);
		right: 0;
		background: #fff;
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		box-shadow: var(--shadow-md);
		z-index: 50;
		min-width: 80px;
		overflow: hidden;
	}
	.dl-menu__item {
		display: block;
		padding: 9px 14px;
		font-size: 13px;
		font-weight: 500;
		color: var(--fg-1);
		text-decoration: none;
	}
	.dl-menu__item:hover {
		background: var(--bg-sunken);
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}
</style>
