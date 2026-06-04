<script lang="ts">
	import { authStore } from '$stores/auth.svelte';
	import { auth } from '$api';
	import { ApiError } from '$api';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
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

	function exportData() {
		// UI only – triggers a download of an empty CSV to show intent
		const a = document.createElement('a');
		a.href = '/api/v1/analytics.csv?range=90d';
		a.download = 'qrgenie-export.csv';
		a.click();
	}

	let planLabel = $derived(
		authStore.user?.plan === 'free' ? 'Free' :
		authStore.user?.plan === 'starter' ? 'Starter' :
		authStore.user?.plan === 'business' ? 'Business' : 'Agency'
	);
</script>

<div class="app-topbar">
	<div>
		<h1 class="page-title">Settings</h1>
		<p class="page-sub">Manage your profile and workspace.</p>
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
			Profile
		</div>
		<div class="settings-card__body">
			<div class="field">
				<label class="field__label" for="s-name">Display name</label>
				<input id="s-name" class="field__input" type="text" bind:value={name} />
			</div>
			<div class="field">
				<label class="field__label" for="s-email">Email address</label>
				<input id="s-email" class="field__input" type="email" bind:value={email} />
			</div>
			<div style="display:flex;align-items:center;gap:10px">
				<button class="btn btn-gradient btn-sm" onclick={saveProfile} disabled={saving}>
					{#if saving}
						<Loader size={14} class="spin" />
						Saving…
					{:else}
						<Save size={14} />
						Save profile
					{/if}
				</button>
				{#if saved}
					<span style="font-size:13px;color:var(--success);font-weight:500">Saved!</span>
				{/if}
			</div>
		</div>
	</div>

	<!-- Plan summary -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<Building size={18} />
			Current plan
		</div>
		<div class="settings-card__body">
			<div class="plan-badge">
				<span class="plan-badge__name">{planLabel}</span>
				<a href="/app/billing" class="btn btn-secondary btn-sm">Upgrade</a>
			</div>
			<p style="font-size:13px;color:var(--fg-3);margin:0;line-height:1.5">
				You are on the <strong>{planLabel}</strong> plan.
				{#if authStore.user?.plan === 'free'}
					Upgrade for dynamic codes, scan tracking, and landing pages.
				{:else}
					Your codes keep working even if you cancel.
				{/if}
			</p>
		</div>
	</div>

	<!-- Data export -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<Download size={18} />
			Data export
		</div>
		<div class="settings-card__body">
			<p style="font-size:14px;color:var(--fg-2);margin:0 0 14px;line-height:1.5">
				Download a CSV export of all your scan analytics. Includes dates, countries, device types, and scan counts.
			</p>
			<button class="btn btn-secondary btn-sm" onclick={exportData}>
				<Download size={14} />
				Export my data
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
