<script lang="ts">
	import { goto } from '$app/navigation';
	import { onMount } from 'svelte';
	import { qrCodes, campaigns } from '$api';
	import { ApiError } from '$api';
	import type { QrType, QrMode, ModuleStyle, Campaign } from '$types';
	import QrBuilder from '$components/app/QrBuilder.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import { Save, Loader } from '@lucide/svelte';

	let mode: QrMode = $state('static');
	let selectedType: QrType = $state('url');
	let content: Record<string, string> = $state({});
	let design = $state({ fg: 'gradient', style: 'square' as ModuleStyle, frame_label: 'SCAN ME', logo: false });
	let name = $state('');
	let destination = $state('');
	let campaignId = $state<string | null>(null);
	let campaignList = $state<Campaign[]>([]);

	let saving = $state(false);
	let error = $state('');

	onMount(async () => {
		try {
			campaignList = await campaigns.list();
		} catch {
			// non-fatal — campaign select just stays empty
		}
	});

	async function save() {
		if (!name.trim()) {
			error = 'Please enter a name for your QR code.';
			return;
		}
		saving = true;
		error = '';
		try {
			const body: Parameters<typeof qrCodes.create>[0] = {
				name: name.trim(),
				qr_type: selectedType,
				mode,
				content,
				design,
				...(mode === 'dynamic' && destination ? { destination } : {}),
				...(campaignId !== null ? { campaign_id: campaignId } : {})
			};
			const code = await qrCodes.create(body);
			goto(`/app/qr-codes/${code.id}`);
		} catch (e) {
			error = e instanceof ApiError ? e.message : 'Failed to save QR code';
		} finally {
			saving = false;
		}
	}
</script>

<div class="app-topbar">
	<div>
		<h1 class="page-title">Create QR code</h1>
		<p class="page-sub">Design, configure, and save a new QR code to your dashboard.</p>
	</div>
	<button class="btn btn-gradient" onclick={save} disabled={saving}>
		{#if saving}
			<Loader size={16} class="spin" />
			Saving…
		{:else}
			<Save size={16} />
			Save to dashboard
		{/if}
	</button>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}

{#if mode === 'dynamic'}
	<div class="create-dest app-card">
		<div class="create-dest__label">Destination URL</div>
		<p class="create-dest__hint">Where should this QR code point? You can change this anytime after printing.</p>
		<input
			class="field__input"
			type="url"
			placeholder="https://your-destination.com"
			bind:value={destination}
		/>
	</div>
{/if}

{#if campaignList.length > 0}
	<div class="create-campaign app-card">
		<div class="create-campaign__label">Campaign <span class="create-campaign__opt">— optional</span></div>
		<select
			class="field__input"
			bind:value={campaignId}
		>
			<option value={null}>No campaign</option>
			{#each campaignList as c}
				<option value={c.id}>{c.name}</option>
			{/each}
		</select>
	</div>
{/if}

<QrBuilder
	bind:mode
	bind:selectedType
	bind:content
	bind:design
	bind:name
/>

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
	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}
	.create-dest {
		padding: 20px 24px;
		margin-bottom: 24px;
	}
	.create-dest__label {
		font-size: 13px;
		font-weight: 600;
		color: var(--fg-2);
		letter-spacing: 0.04em;
		text-transform: uppercase;
		margin-bottom: 6px;
	}
	.create-dest__hint {
		font-size: 13px;
		color: var(--fg-3);
		margin: 0 0 12px;
	}
	.create-campaign {
		padding: 18px 24px;
		margin-bottom: 24px;
	}
	.create-campaign__label {
		font-size: 13px;
		font-weight: 600;
		color: var(--fg-2);
		letter-spacing: 0.04em;
		text-transform: uppercase;
		margin-bottom: 10px;
	}
	.create-campaign__opt {
		text-transform: none;
		letter-spacing: 0;
		font-weight: 400;
		color: var(--fg-4);
	}
</style>
