<script lang="ts">
	import { onMount } from 'svelte';
	import { authStore } from '$stores/auth.svelte';
	import { auth, invoices as invoicesApi, ApiError, getToken } from '$api';
	import type { Invoice } from '$types';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import { m } from '$lib/paraglide/messages';
	import { Save, Loader, Download, User, Building, FileText, Receipt } from '@lucide/svelte';

	// ── Profile ──────────────────────────────────────────────────────────────
	let name = $state(authStore.user?.name ?? '');
	let email = $state(authStore.user?.email ?? '');
	let savingProfile = $state(false);
	let savedProfile = $state(false);
	let profileError = $state('');

	// Sync profile fields when auth store resolves
	$effect(() => {
		if (authStore.user) {
			name = authStore.user.name;
			email = authStore.user.email;
		}
	});

	async function saveProfile() {
		savingProfile = true;
		profileError = '';
		savedProfile = false;
		try {
			const updated = await auth.updateMe({ name, email });
			authStore.user = updated;
			savedProfile = true;
			setTimeout(() => (savedProfile = false), 2500);
		} catch (e) {
			profileError = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			savingProfile = false;
		}
	}

	// ── Billing info ─────────────────────────────────────────────────────────
	let isCompany = $state((authStore.user?.buyer_type ?? 'person') === 'company');
	let companyName = $state(authStore.user?.company_name ?? '');
	let nip = $state(authStore.user?.nip ?? '');
	let street = $state(authStore.user?.street ?? '');
	let city = $state(authStore.user?.city ?? '');
	let zip = $state(authStore.user?.zip ?? '');
	let countrycode = $state(authStore.user?.countrycode ?? 'PL');

	let savingBilling = $state(false);
	let savedBilling = $state(false);
	let billingError = $state('');

	// Sync billing fields when auth store resolves
	$effect(() => {
		if (authStore.user) {
			isCompany = (authStore.user.buyer_type ?? 'person') === 'company';
			companyName = authStore.user.company_name ?? '';
			nip = authStore.user.nip ?? '';
			street = authStore.user.street ?? '';
			city = authStore.user.city ?? '';
			zip = authStore.user.zip ?? '';
			countrycode = authStore.user.countrycode ?? 'PL';
		}
	});

	async function saveBillingInfo() {
		savingBilling = true;
		billingError = '';
		savedBilling = false;
		try {
			const updated = await auth.updateMe({
				buyer_type: isCompany ? 'company' : 'person',
				company_name: isCompany ? companyName : null,
				nip: isCompany ? nip : null,
				street,
				city,
				zip,
				countrycode
			});
			authStore.user = updated;
			savedBilling = true;
			setTimeout(() => (savedBilling = false), 2500);
		} catch (e) {
			billingError = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			savingBilling = false;
		}
	}

	// Mirrors User#has_complete_billing? — drives the completeness hint shown
	// below the billing-info save button. Backend is the source of truth on
	// validation; this is purely cosmetic feedback before the user saves.
	let billingComplete = $derived(
		street.trim() !== '' && city.trim() !== '' && zip.trim() !== '' &&
		(!isCompany || (companyName.trim() !== '' && nip.trim() !== ''))
	);

	// ── Invoices ─────────────────────────────────────────────────────────────
	// Stub: the invoice list endpoint and PDF attachment land in tasks #25/#26.
	// The card renders the same table shell so the layout is locked in; it will
	// show real data once invoicesApi.list() is wired to a real backend route.
	let invoiceList = $state<Invoice[]>([]);
	let invoicesLoading = $state(false);
	let invoicesError = $state('');

	async function loadInvoices() {
		// TODO: uncomment once GET /api/v1/invoices lands (task #25/#26)
		// invoicesLoading = true;
		// invoicesError = '';
		// try {
		//   invoiceList = await invoicesApi.list();
		// } catch (e) {
		//   invoicesError = e instanceof ApiError ? e.message : m.settings_invoices_load_error();
		// } finally {
		//   invoicesLoading = false;
		// }
	}

	function formatAmount(cents: number, currency: string): string {
		return new Intl.NumberFormat(undefined, {
			style: 'currency',
			currency: currency.toUpperCase()
		}).format(cents / 100);
	}

	function formatDate(iso: string): string {
		return new Date(iso).toLocaleDateString(undefined, {
			year: 'numeric',
			month: 'short',
			day: 'numeric'
		});
	}

	// ── Data export ───────────────────────────────────────────────────────────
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

	onMount(() => {
		loadInvoices();
	});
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

{#if profileError}
	<ErrorAlert message={profileError} onclose={() => (profileError = '')} />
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
				<button class="btn btn-gradient btn-sm" onclick={saveProfile} disabled={savingProfile}>
					{#if savingProfile}
						<Loader size={14} class="spin" />
						{m.settings_saving()}
					{:else}
						<Save size={14} />
						{m.settings_save_profile()}
					{/if}
				</button>
				{#if savedProfile}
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

	<!-- Billing info -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<Receipt size={18} />
			{m.settings_billing_section()}
		</div>
		<div class="settings-card__body">
			<p style="font-size:13px;color:var(--fg-3);margin:0;line-height:1.5">
				{m.settings_billing_body()}
			</p>

			{#if billingError}
				<ErrorAlert message={billingError} onclose={() => (billingError = '')} />
			{/if}

			<!-- Company toggle -->
			<label class="toggle-row">
				<input
					type="checkbox"
					class="toggle-check"
					bind:checked={isCompany}
				/>
				<span class="toggle-track">
					<span class="toggle-thumb"></span>
				</span>
				<span class="toggle-label">{m.settings_billing_company_toggle()}</span>
			</label>

			<!-- Company fields (only when toggled on) -->
			{#if isCompany}
				<div class="field">
					<label class="field__label" for="s-company-name">{m.settings_billing_company_name()}</label>
					<input
						id="s-company-name"
						class="field__input"
						type="text"
						placeholder={m.settings_billing_company_name_placeholder()}
						bind:value={companyName}
					/>
				</div>
				<div class="field">
					<label class="field__label" for="s-nip">{m.settings_billing_nip()}</label>
					<input
						id="s-nip"
						class="field__input"
						type="text"
						inputmode="numeric"
						maxlength="10"
						placeholder={m.settings_billing_nip_placeholder()}
						bind:value={nip}
					/>
					<span class="field__hint">{m.settings_billing_nip_hint()}</span>
				</div>
			{/if}

			<!-- Address fields (always shown) -->
			<div class="field">
				<label class="field__label" for="s-street">{m.settings_billing_street()}</label>
				<input
					id="s-street"
					class="field__input"
					type="text"
					placeholder={m.settings_billing_street_placeholder()}
					bind:value={street}
				/>
			</div>
			<div class="field-row">
				<div class="field">
					<label class="field__label" for="s-city">{m.settings_billing_city()}</label>
					<input
						id="s-city"
						class="field__input"
						type="text"
						placeholder={m.settings_billing_city_placeholder()}
						bind:value={city}
					/>
				</div>
				<div class="field field--narrow">
					<label class="field__label" for="s-zip">{m.settings_billing_zip()}</label>
					<input
						id="s-zip"
						class="field__input"
						type="text"
						placeholder={m.settings_billing_zip_placeholder()}
						bind:value={zip}
					/>
				</div>
			</div>

			<div style="display:flex;align-items:center;gap:10px">
				<button class="btn btn-gradient btn-sm" onclick={saveBillingInfo} disabled={savingBilling}>
					{#if savingBilling}
						<Loader size={14} class="spin" />
						{m.settings_saving()}
					{:else}
						<Save size={14} />
						{m.settings_billing_save()}
					{/if}
				</button>
				{#if savedBilling}
					<span style="font-size:13px;color:var(--success);font-weight:500">{m.settings_billing_saved()}</span>
				{/if}
			</div>

			<!-- Completeness hint — mirrors User#has_complete_billing? -->
			{#if billingComplete}
				<p class="billing-hint billing-hint--ok">{m.settings_billing_complete()}</p>
			{:else if isCompany}
				<p class="billing-hint billing-hint--warn">{m.settings_billing_incomplete_company()}</p>
			{:else}
				<p class="billing-hint billing-hint--warn">{m.settings_billing_incomplete_person()}</p>
			{/if}
		</div>
	</div>

	<!-- Invoices — stub until GET /api/v1/invoices lands (tasks #25/#26) -->
	<div class="app-card settings-card">
		<div class="settings-card__head">
			<FileText size={18} />
			{m.settings_invoices_section()}
		</div>
		<div class="settings-card__body">
			{#if invoicesLoading}
				<div class="invoices-loading">
					<Loader size={16} class="spin" />
				</div>
			{:else if invoicesError}
				<ErrorAlert message={invoicesError} onclose={() => (invoicesError = '')} />
			{:else if invoiceList.length === 0}
				<p class="invoices-empty">{m.settings_invoices_coming_soon()}</p>
			{:else}
				<table class="invoices-table">
					<thead>
						<tr>
							<th>{m.settings_invoices_col_date()}</th>
							<th>{m.settings_invoices_col_amount()}</th>
							<th>{m.settings_invoices_col_status()}</th>
							<th>{m.settings_invoices_col_invoice()}</th>
						</tr>
					</thead>
					<tbody>
						{#each invoiceList as inv}
							<tr>
								<td>{formatDate(inv.created_at)}</td>
								<td>{formatAmount(inv.amount_cents, inv.currency)}</td>
								<td>
									<span
										class="inv-status"
										class:inv-status--paid={inv.status === 'succeeded'}
										class:inv-status--refunded={inv.status === 'refunded'}
									>
										{inv.status === 'succeeded'
											? m.settings_invoice_status_succeeded()
											: m.settings_invoice_status_refunded()}
									</span>
								</td>
								<td>
									{#if inv.document_url}
										<a
											href={inv.document_url}
											target="_blank"
											rel="noopener noreferrer"
											class="btn btn-secondary btn-xs"
										>
											<Download size={12} />
											{m.settings_invoices_download()}
										</a>
									{:else if inv.correction_document_url}
										<a
											href={inv.correction_document_url}
											target="_blank"
											rel="noopener noreferrer"
											class="btn btn-secondary btn-xs"
										>
											<Download size={12} />
											{m.settings_invoices_download()}
										</a>
									{:else}
										<span style="font-size:12px;color:var(--fg-4)">—</span>
									{/if}
								</td>
							</tr>
						{/each}
					</tbody>
				</table>
			{/if}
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

	/* Billing completeness hint */
	.billing-hint {
		font-size: 12px;
		font-weight: 500;
		margin: 0;
		padding: 8px 12px;
		border-radius: var(--r-md);
		line-height: 1.4;
	}
	.billing-hint--ok {
		background: var(--success-subtle, #f0faf4);
		color: var(--success, #16a34a);
	}
	.billing-hint--warn {
		background: var(--warning-subtle);
		color: var(--warning);
	}

	/* Company toggle */
	.toggle-row {
		display: flex;
		align-items: center;
		gap: 10px;
		cursor: pointer;
		user-select: none;
	}
	.toggle-check {
		position: absolute;
		opacity: 0;
		width: 0;
		height: 0;
	}
	.toggle-track {
		position: relative;
		width: 36px;
		height: 20px;
		background: var(--border-default);
		border-radius: var(--r-pill);
		flex-shrink: 0;
		transition: background 0.15s;
	}
	.toggle-check:checked + .toggle-track {
		background: var(--accent);
	}
	.toggle-thumb {
		position: absolute;
		top: 2px;
		left: 2px;
		width: 16px;
		height: 16px;
		background: #fff;
		border-radius: 50%;
		transition: transform 0.15s;
		box-shadow: 0 1px 3px rgba(0, 0, 0, 0.15);
	}
	.toggle-check:checked + .toggle-track .toggle-thumb {
		transform: translateX(16px);
	}
	.toggle-label {
		font-size: 13px;
		font-weight: 500;
		color: var(--ink);
	}

	/* Field hint */
	.field__hint {
		font-size: 11px;
		color: var(--fg-4);
		margin-top: 4px;
		display: block;
	}

	/* Side-by-side city + zip */
	.field-row {
		display: grid;
		grid-template-columns: 1fr auto;
		gap: 10px;
	}
	.field--narrow {
		width: 120px;
	}

	/* Invoices table */
	.invoices-loading {
		display: flex;
		justify-content: center;
		padding: 20px 0;
		color: var(--fg-3);
	}
	.invoices-empty {
		font-size: 13px;
		color: var(--fg-3);
		margin: 0;
	}
	.invoices-table {
		width: 100%;
		border-collapse: collapse;
		font-size: 13px;
	}
	.invoices-table th {
		text-align: left;
		font-size: 11px;
		font-weight: 600;
		letter-spacing: 0.05em;
		text-transform: uppercase;
		color: var(--fg-3);
		padding: 0 0 10px;
		border-bottom: 1px solid var(--border-subtle);
	}
	.invoices-table td {
		padding: 10px 0;
		border-bottom: 1px solid var(--border-subtle);
		color: var(--fg-2);
		vertical-align: middle;
	}
	.invoices-table tr:last-child td {
		border-bottom: none;
	}
	.invoices-table th:not(:first-child),
	.invoices-table td:not(:first-child) {
		padding-left: 12px;
	}

	.inv-status {
		display: inline-block;
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.05em;
		text-transform: uppercase;
		padding: 2px 8px;
		border-radius: var(--r-pill);
		background: var(--bg-muted);
		color: var(--fg-3);
	}
	.inv-status--paid {
		background: var(--success-subtle, #f0faf4);
		color: var(--success, #16a34a);
	}
	.inv-status--refunded {
		background: var(--warning-subtle);
		color: var(--warning);
	}

	/* btn-xs variant for invoice download link */
	:global(.btn-xs) {
		font-size: 11px;
		padding: 4px 10px;
		gap: 5px;
		height: auto;
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}
</style>
