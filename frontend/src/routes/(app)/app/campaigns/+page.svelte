<script lang="ts">
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';
	import { campaigns } from '$api';
	import { ApiError } from '$api';
	import type { Campaign } from '$types';
	import EmptyState from '$components/app/EmptyState.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import {
		Plus,
		Folder,
		Pencil,
		Trash2,
		Check,
		X,
		QrCode as QrIcon,
		BarChart2,
		Loader
	} from '@lucide/svelte';
	import { m } from '$lib/paraglide/messages';

	let campList: Campaign[] = $state([]);
	let loading = $state(true);
	let error = $state('');
	let actionError = $state('');

	// Create form
	let showCreate = $state(false);
	let newName = $state('');
	let newColor = $state('#0176E4');
	let creating = $state(false);

	// Edit state
	let editingId = $state<string | null>(null);
	let editName = $state('');
	let editColor = $state('');
	let editSaving = $state(false);

	let busyIds = $state<Set<string>>(new Set());

	const PALETTE = ['#0176E4', '#01B5B1', '#00A471', '#C8324B', '#C77A0A', '#7C3AED', '#EA580C', '#0f766e'];

	onMount(async () => {
		try {
			campList = await campaigns.list();
		} catch (e) {
			error = e instanceof ApiError ? e.message : 'Failed to load campaigns';
		} finally {
			loading = false;
		}
	});

	async function create() {
		if (!newName.trim()) return;
		creating = true;
		actionError = '';
		try {
			const camp = await campaigns.create({ name: newName.trim(), color: newColor });
			campList = [...campList, camp];
			newName = '';
			newColor = '#0176E4';
			showCreate = false;
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Create failed';
		} finally {
			creating = false;
		}
	}

	function startEdit(camp: Campaign) {
		editingId = camp.id;
		editName = camp.name;
		editColor = camp.color;
	}

	async function saveEdit(camp: Campaign) {
		editSaving = true;
		actionError = '';
		try {
			const updated = await campaigns.update(camp.id, { name: editName, color: editColor });
			campList = campList.map((c) => (c.id === camp.id ? updated : c));
			editingId = null;
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			editSaving = false;
		}
	}

	async function doDelete(camp: Campaign) {
		if (!confirm(m.camp_confirm_delete({ name: camp.name }))) return;
		busyIds = new Set([...busyIds, camp.id]);
		try {
			await campaigns.destroy(camp.id);
			campList = campList.filter((c) => c.id !== camp.id);
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Delete failed';
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== camp.id));
		}
	}
</script>

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.camp_page_title()}</h1>
		<p class="page-sub">{m.camp_page_sub()}</p>
	</div>
	<button class="btn btn-gradient" onclick={() => (showCreate = !showCreate)}>
		<Plus size={16} />
		{m.camp_btn_new()}
	</button>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}
{#if actionError}
	<ErrorAlert message={actionError} onclose={() => (actionError = '')} />
{/if}

{#if showCreate}
	<div class="app-card create-form">
		<div class="create-form__title">{m.camp_create_form_title()}</div>
		<div class="create-form__row">
			<div class="field" style="flex:1">
				<label class="field__label" for="camp-name">{m.camp_field_name_label()}</label>
				<input
					id="camp-name"
					class="field__input"
					type="text"
					placeholder={m.camp_field_name_placeholder()}
					bind:value={newName}
					onkeydown={(e) => e.key === 'Enter' && create()}
				/>
			</div>
			<div>
				<div class="field__label" style="font-size:12px;font-weight:600;color:var(--fg-2);margin-bottom:6px">{m.camp_field_color_label()}</div>
				<div class="palette">
					{#each PALETTE as c}
						<button
							class="palette-dot"
							class:is-active={newColor === c}
							style="background:{c}"
							onclick={() => (newColor = c)}
						></button>
					{/each}
				</div>
			</div>
		</div>
		<div class="create-form__actions">
			<button class="btn btn-secondary btn-sm" onclick={() => (showCreate = false)}>{m.camp_btn_cancel()}</button>
			<button class="btn btn-gradient btn-sm" onclick={create} disabled={creating || !newName.trim()}>
				{#if creating}<Loader size={14} class="spin" />{/if}
				{m.camp_btn_create()}
			</button>
		</div>
	</div>
{/if}

{#if loading}
	<div class="camp-grid">
		{#each Array(4) as _}
			<div class="skeleton-camp"></div>
		{/each}
	</div>
{:else if campList.length === 0}
	<div class="app-card">
		<EmptyState
			icon={Folder}
			title={m.camp_empty_title()}
			body={m.camp_empty_body()}
			cta={m.camp_empty_cta()}
			onclick={() => (showCreate = true)}
		/>
	</div>
{:else}
	<div class="camp-grid">
		{#each campList as camp}
			<div class="camp-card app-card" class:is-busy={busyIds.has(camp.id)}>
				{#if editingId === camp.id}
					<div class="camp-edit">
						<input
							class="field__input"
							type="text"
							bind:value={editName}
							onkeydown={(e) => e.key === 'Enter' && saveEdit(camp)}
						/>
						<div class="palette" style="margin-top:8px">
							{#each PALETTE as c}
								<button
									class="palette-dot"
									class:is-active={editColor === c}
									style="background:{c}"
									onclick={() => (editColor = c)}
								></button>
							{/each}
						</div>
						<div style="display:flex;gap:6px;margin-top:10px">
							<button class="icon-btn" onclick={() => saveEdit(camp)} disabled={editSaving}>
								{#if editSaving}<Loader size={15} class="spin" />{:else}<Check size={15} />{/if}
							</button>
							<button class="icon-btn" onclick={() => (editingId = null)}>
								<X size={15} />
							</button>
						</div>
					</div>
				{:else}
					<div class="camp-card__header">
						<div class="camp-icon" style="background:{camp.color}20;color:{camp.color}">
							<Folder size={22} />
						</div>
						<div class="camp-actions">
							<button class="icon-btn" onclick={() => startEdit(camp)} title={m.camp_btn_rename_title()}>
								<Pencil size={15} />
							</button>
							<button class="icon-btn icon-btn--danger" onclick={() => doDelete(camp)} title={m.camp_btn_delete_title()}>
								<Trash2 size={15} />
							</button>
						</div>
					</div>
					<div class="camp-card__name">{camp.name}</div>
					<div class="camp-card__stats">
						<div class="camp-stat">
							<QrIcon size={13} />
							{m.camp_stat_codes({ count: camp.qr_codes_count })}
						</div>
						<div class="camp-stat">
							<BarChart2 size={13} />
							{m.camp_stat_scans({ count: camp.scan_count })}
						</div>
					</div>
					<a
						href="/app/qr-codes?campaign={camp.id}"
						class="btn btn-secondary btn-sm"
						style="width:100%;margin-top:14px;text-align:center"
					>
						{m.camp_btn_view_codes()}
					</a>
				{/if}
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

	.create-form {
		padding: 22px;
		margin-bottom: 20px;
	}
	.create-form__title {
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
		margin-bottom: 14px;
	}
	.create-form__row {
		display: flex;
		gap: 20px;
		align-items: flex-start;
		flex-wrap: wrap;
	}
	.create-form__actions {
		display: flex;
		gap: 8px;
		justify-content: flex-end;
		margin-top: 14px;
	}

	.palette {
		display: flex;
		gap: 6px;
		flex-wrap: wrap;
	}
	.palette-dot {
		width: 22px;
		height: 22px;
		border-radius: 50%;
		border: 2px solid #fff;
		box-shadow: 0 0 0 1px var(--border-default);
		cursor: pointer;
		transition: transform 140ms;
	}
	.palette-dot:hover {
		transform: scale(1.12);
	}
	.palette-dot.is-active {
		box-shadow: 0 0 0 2px var(--accent);
	}

	.camp-grid {
		display: grid;
		grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
		gap: 16px;
	}

	.skeleton-camp {
		height: 160px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.camp-card {
		padding: 20px;
	}
	.camp-card.is-busy {
		opacity: 0.6;
		pointer-events: none;
	}
	.camp-card__header {
		display: flex;
		align-items: flex-start;
		justify-content: space-between;
		margin-bottom: 14px;
	}
	.camp-icon {
		width: 48px;
		height: 48px;
		border-radius: var(--r-md);
		display: flex;
		align-items: center;
		justify-content: center;
	}
	.camp-actions {
		display: flex;
		gap: 4px;
	}
	.camp-card__name {
		font-size: 16px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
		margin-bottom: 8px;
	}
	.camp-card__stats {
		display: flex;
		gap: 14px;
		flex-wrap: wrap;
	}
	.camp-stat {
		display: flex;
		align-items: center;
		gap: 5px;
		font-size: 13px;
		color: var(--fg-3);
	}

	.camp-edit input {
		width: 100%;
	}

	.icon-btn {
		display: flex;
		align-items: center;
		padding: 6px;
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
</style>
