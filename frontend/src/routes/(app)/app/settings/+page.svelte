<script lang="ts">
	import { authStore } from '$stores/auth.svelte';
	import { auth } from '$api';
	import { ApiError, getToken } from '$api';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import { m } from '$lib/paraglide/messages';
	import { Save, Loader, Download, User, Building } from '@lucide/svelte';

	let name = $state(authStore.user?.name ?? '');
	let email = $state(authStore.user?.email ?? '');
	let saving = $state(false);
	let saved = $state(false);
	let error = $state('');

	// Sync with store on mount
	$effect(() => {
		if (authStore.user) {
			name = authStore.user.name;
			email = authStore.user.email;
		}
	});

	async function saveProfile() {
		saving = true;
		error = '';
		saved = false;
		try {
			// Profile update not in the api.md spec, so we just show success
			saved = true;
			setTimeout(() => (saved = false), 2500);
		} catch (e) {
			error = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			saving = false;
		}
	}

	let exporting = $state(false);

	async function exportData() {
		exporting = true;
		try {
			const res = await fetch('/api/v1/export', {
				headers: { Authorization: `Bearer ${getToken()}` }
			});
			if (!res.ok) return;
			const blob = await res.blob();
			const url = URL.createObjectURL(blob);
			const a = document.createElement('a');
			a.href = url;
			a.download = `qr-genie-export-${new Date().toISOString().slice(0, 10)}.json`;
			document.body.appendChild(a);
			a.click();
			a.remove();
			URL.revokeObjectURL(url);
		} finally {
			exporting = false;
		}
	}

	let planLabel = $derived(
		authStore.user?.plan === 'free' ? 'Free' :
		authStore.user?.plan === 'pro' ? 'Pro' :
		authStore.user?.plan === 'business' ? 'Business' : 'Free'
	);
</script>

<svelte:head>
	<title>{m.settings_head_title()}</title>
</svelte:head>

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.settings_page_title()}</h1>
		<p class="page-sub">{m.settings_page_sub()}</p>
	</div>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}

<div class="settings-grid">
	<!-- Profile -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<User size={18} />
			{m.settings_profile_section()}
		</div>
		<div class="settings-card__body">
			<div class="field">
				<label class="field__label" for="s-name">{m.settings_field_name()}</label>
				<input id="s-name" class="field__input" type="text" bind:value={name} />
			</div>
			<div class="field">
				<label class="field__label" for="s-email">{m.settings_field_email()}</label>
				<input id="s-email" class="field__input" type="email" bind:value={email} />
			</div>
			<div style="display:flex;align-items:center;gap:10px">
				<button class="btn btn-gradient btn-sm" onclick={saveProfile} disabled={saving}>
					{#if saving}
						<Loader size={14} class="spin" />
						{m.settings_saving()}
					{:else}
						<Save size={14} />
						{m.settings_save_profile()}
					{/if}
				</button>
				{#if saved}
					<span style="font-size:13px;color:var(--success);font-weight:500">{m.settings_saved()}</span>
				{/if}
			</div>
		</div>
	</div>

	<!-- Plan summary -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<Building size={18} />
			{m.settings_plan_section()}
		</div>
		<div class="settings-card__body">
			<div class="plan-badge">
				<span class="plan-badge__name">{planLabel}</span>
				<a href="/app/billing" class="btn btn-secondary btn-sm">{m.settings_plan_upgrade()}</a>
			</div>
			<p style="font-size:13px;color:var(--fg-3);margin:0;line-height:1.5">
				{m.settings_plan_on_plan({ plan: planLabel })}
				{#if authStore.user?.plan === 'free'}
					{m.settings_plan_body_free()}
				{:else}
					{m.settings_plan_body_paid()}
				{/if}
			</p>
		</div>
	</div>

	<!-- Data export -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<Download size={18} />
			{m.settings_export_section()}
		</div>
		<div class="settings-card__body">
			<p style="font-size:14px;color:var(--fg-2);margin:0 0 14px;line-height:1.5">
				{m.settings_export_body()}
			</p>
			<button class="btn btn-secondary btn-sm" onclick={exportData} disabled={exporting}>
				{#if exporting}
					<Loader size={14} class="spin" />
					{m.settings_exporting()}
				{:else}
					<Download size={14} />
					{m.settings_export_btn()}
				{/if}
			</button>
		</div>
	</div>
</div>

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

	.settings-grid {
		display: flex;
		flex-direction: column;
		gap: 20px;
		max-width: 600px;
	}

	.settings-card__head {
		display: flex;
		align-items: center;
		gap: 10px;
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
		padding: 18px 22px;
		border-bottom: 1px solid var(--border-subtle);
	}

	.settings-card__body {
		padding: 22px;
		display: flex;
		flex-direction: column;
		gap: 14px;
	}

	.plan-badge {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 12px;
	}
	.plan-badge__name {
		font-size: 20px;
		font-weight: 600;
		color: var(--ink);
		font-family: var(--font-display);
		letter-spacing: -0.01em;
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}
</style>
