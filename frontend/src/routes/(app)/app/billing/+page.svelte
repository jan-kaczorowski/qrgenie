<script lang="ts">
	import { onMount } from 'svelte';
	import { page } from '$app/stores';
	import { authStore } from '$stores/auth.svelte';
	import { Check, Loader, CreditCard, CheckCircle, XCircle } from '@lucide/svelte';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';
	import { billing, ApiError } from '$api';
	import type { BillingStatus, BillingInterval } from '$api';
	import { m } from '$lib/paraglide/messages';

	// Billing status loaded from the API
	let billingStatus = $state<BillingStatus | null>(null);
	let loadError = $state('');

	// Interval toggle — monthly by default
	let interval = $state<BillingInterval>('month');

	// In-flight states
	let checkoutLoading = $state<string | null>(null); // plan id while loading
	let portalLoading = $state(false);

	// Checkout return banners
	let checkoutResult = $state<'success' | 'cancel' | null>(null);
	let checkoutPlanName = $state('');

	// Derived: which plan is active (from billing API, fallback to auth store)
	let currentPlan = $derived(billingStatus?.plan ?? authStore.user?.plan ?? 'free');

	// A cancellation (or downgrade-to-free) that has been made in Stripe but is
	// NOT yet effective: Stripe keeps the subscription `active` until period end,
	// so the paid plan is still rolling. We surface the current plan AND the
	// pending end, rather than prematurely showing the user as downgraded.
	// (A scheduled downgrade to a *different paid* plan would need Stripe
	// Subscription Schedules on the backend — not tracked yet.)
	let sub = $derived(billingStatus?.subscription ?? null);
	// Avoid mixing && / || here: `&&` binds tighter than `||`, and the minifier
	// drops the grouping parens, so `A && (C || D)` becomes `A && C || D` — which
	// both changes the logic AND, without optional chaining, dereferenced a null
	// `sub` on initial render (the "spinner forever" crash). `.includes` sidesteps
	// the precedence trap entirely.
	let pendingCancel = $derived(
		!!sub?.cancel_at_period_end && ['active', 'trialing'].includes(sub?.status ?? '')
	);
	let periodEnd = $derived(sub?.current_period_end ? formatDate(sub.current_period_end) : '');
	let currentPlanName = $derived(PLANS.find((p) => p.id === currentPlan)?.name ?? String(currentPlan));

	// Tier ordering mirrors the backend PLAN_TIER — decides upgrade vs downgrade.
	const PLAN_TIER: Record<string, number> = { free: 0, pro: 1, business: 2 };
	function planName(planKey: string | null | undefined): string {
		if (!planKey) return '';
		return PLANS.find((p) => p.id === planKey)?.name ?? String(planKey);
	}

	// A scheduled change to a DIFFERENT paid plan taking effect at period end
	// (Stripe Subscription Schedule → pending_plan_key on the backend). Distinct
	// from pendingCancel (downgrade-to-Free), which uses cancel_at_period_end.
	let pendingDowngrade = $derived(!!sub?.pending_plan_key);
	let pendingPlanKey = $derived(sub?.pending_plan_key ?? null);
	let pendingPlanName = $derived(sub?.pending_plan_name ?? planName(pendingPlanKey));
	let pendingDowngradeDate = $derived(
		sub?.pending_plan_effective_at ? formatDate(sub.pending_plan_effective_at) : periodEnd
	);

	let downgradeLoading = $state(false);

	async function loadBillingStatus() {
		loadError = '';
		try {
			billingStatus = await billing.billingStatus();
			// Keep auth store plan in sync
			if (authStore.user && billingStatus.plan !== authStore.user.plan) {
				authStore.user = { ...authStore.user, plan: billingStatus.plan as typeof authStore.user.plan };
			}
		} catch (e) {
			loadError = e instanceof ApiError ? e.message : m.billing_load_error();
		}
	}

	async function startCheckout(planId: string) {
		if (planId === currentPlan) return;
		// The Free plan has no Stripe product — paid users downgrade via the
		// billing portal (where they can cancel or switch). Never POST /checkout
		// for the free tier.
		if (planId === 'free') {
			await openPortal();
			return;
		}

		// Paid→paid DOWNGRADE (target tier < current paid tier): schedule the
		// change at period end via change_plan instead of opening Checkout (which
		// would create a second subscription). Upgrades keep the Checkout flow.
		const targetTier = PLAN_TIER[planId] ?? 0;
		const currentTier = PLAN_TIER[currentPlan] ?? 0;
		if (currentPlan !== 'free' && targetTier < currentTier) {
			await scheduleDowngrade(planId);
			return;
		}

		checkoutLoading = planId;
		try {
			const { url } = await billing.checkout({ plan: planId, interval });
			window.location.href = url;
		} catch (e) {
			// Reset so user can retry; surface error inline
			loadError = e instanceof ApiError ? e.message : m.billing_load_error();
			checkoutLoading = null;
		}
	}

	// Schedule a downgrade to a lower PAID plan (effective at period end).
	async function scheduleDowngrade(planId: string) {
		loadError = '';
		checkoutLoading = planId;
		try {
			const res = await billing.changePlan({ plan: planId, interval });
			if (res.action === 'scheduled') {
				await loadBillingStatus();
			} else {
				// Backend decided this was an upgrade/portal case after all.
				window.location.href = res.url;
				return;
			}
		} catch (e) {
			loadError = e instanceof ApiError ? e.message : m.billing_load_error();
		} finally {
			checkoutLoading = null;
		}
	}

	// Undo a scheduled downgrade — releases the Stripe schedule; keeps current plan.
	async function undoDowngrade() {
		loadError = '';
		downgradeLoading = true;
		try {
			await billing.cancelDowngrade();
			await loadBillingStatus();
		} catch (e) {
			loadError = e instanceof ApiError ? e.message : m.billing_load_error();
		} finally {
			downgradeLoading = false;
		}
	}

	async function openPortal() {
		portalLoading = true;
		try {
			const { url } = await billing.billingPortal();
			window.location.href = url;
		} catch (e) {
			loadError = e instanceof ApiError ? e.message : m.billing_load_error();
			portalLoading = false;
		}
	}

	function formatDate(iso: string): string {
		return new Date(iso).toLocaleDateString(undefined, { year: 'numeric', month: 'long', day: 'numeric' });
	}

	onMount(async () => {
		// Handle Stripe return query params
		const qs = $page.url.searchParams;
		if (qs.get('checkout') === 'success') {
			checkoutResult = 'success';
			// Reload billing status to reflect the new plan
			await loadBillingStatus();
			checkoutPlanName = billingStatus?.subscription?.product?.name ?? '';
		} else if (qs.get('checkout') === 'cancel') {
			checkoutResult = 'cancel';
			await loadBillingStatus();
		} else {
			await loadBillingStatus();
		}

		// Clean the query params from the URL without a navigation
		if (qs.has('checkout')) {
			const clean = new URL(window.location.href);
			clean.searchParams.delete('checkout');
			history.replaceState(history.state, '', clean.toString());
		}
	});
</script>

<svelte:head>
	<title>{m.billing_head_title()}</title>
</svelte:head>

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.billing_page_title()}</h1>
		<p class="page-sub">{m.billing_page_sub()}</p>
	</div>
	{#if currentPlan !== 'free'}
		<button
			class="btn btn-secondary btn-sm"
			onclick={openPortal}
			disabled={portalLoading}
		>
			{#if portalLoading}
				<Loader size={14} class="spin" />
				{m.billing_portal_loading()}
			{:else}
				<CreditCard size={14} />
				{m.billing_manage_billing()}
			{/if}
		</button>
	{/if}
</div>

<!-- Checkout return banners -->
{#if checkoutResult === 'success'}
	<div class="billing-banner billing-banner--success" role="alert">
		<CheckCircle size={16} class="ic" />
		<span>{m.billing_checkout_success({ plan: checkoutPlanName })}</span>
		<button class="billing-banner__close" onclick={() => (checkoutResult = null)}>×</button>
	</div>
{:else if checkoutResult === 'cancel'}
	<div class="billing-banner billing-banner--cancel" role="alert">
		<XCircle size={16} class="ic" />
		<span>{m.billing_checkout_cancel()}</span>
		<button class="billing-banner__close" onclick={() => (checkoutResult = null)}>×</button>
	</div>
{/if}

<!-- Load error -->
{#if loadError}
	<div class="billing-notice billing-notice--error" role="alert">
		<span class="billing-notice__dot"></span>
		{loadError}
		<button class="billing-banner__close" onclick={() => (loadError = '')}>×</button>
	</div>
{/if}

<!-- Pending cancellation / downgrade-to-free: still active, ends at period end -->
{#if pendingCancel}
	<div class="billing-notice billing-notice--pending" role="status">
		<div class="billing-pending__text">
			<strong>{m.billing_pending_title({ plan: currentPlanName })}</strong>
			<span>{m.billing_pending_body({ date: periodEnd })}</span>
		</div>
		<button
			class="btn btn-ink btn-sm billing-pending__cta"
			onclick={openPortal}
			disabled={portalLoading}
		>
			{#if portalLoading}<Loader size={14} class="spin" />{/if}
			{m.billing_pending_resume()}
		</button>
	</div>
{/if}

<!-- Pending paid→paid downgrade: still on current plan, switches at period end -->
{#if pendingDowngrade}
	<div class="billing-notice billing-notice--pending" role="status">
		<div class="billing-pending__text">
			<strong>{m.billing_pending_downgrade_title({ plan: pendingPlanName })}</strong>
			<span>{m.billing_pending_downgrade_body({ plan: pendingPlanName, date: pendingDowngradeDate })}</span>
		</div>
		<button
			class="btn btn-ink btn-sm billing-pending__cta"
			onclick={undoDowngrade}
			disabled={downgradeLoading}
		>
			{#if downgradeLoading}<Loader size={14} class="spin" />{/if}
			{m.billing_pending_downgrade_undo()}
		</button>
	</div>
{/if}

<!-- Subscription status strip -->
{#if billingStatus?.subscription}
	{@const sub = billingStatus.subscription}
	<div class="sub-status">
		<span
			class="sub-status__badge"
			class:sub-status__badge--active={sub.status === 'active' && !sub.cancel_at_period_end}
			class:sub-status__badge--ending={sub.cancel_at_period_end}
		>
			{#if sub.status === 'active'}{m.billing_sub_status_active()}
			{:else if sub.status === 'trialing'}{m.billing_sub_status_trialing()}
			{:else if sub.status === 'past_due'}{m.billing_sub_status_past_due()}
			{:else}{m.billing_sub_status_canceled()}
			{/if}
		</span>
		<span class="sub-status__detail">
			{sub.product.name} ·
			{#if sub.cancel_at_period_end}
				{m.billing_sub_cancels({ date: formatDate(sub.current_period_end) })}
			{:else}
				{m.billing_sub_renews({ date: formatDate(sub.current_period_end) })}
			{/if}
		</span>
	</div>
{/if}

<!-- Monthly / Annual toggle -->
<div class="interval-toggle">
	<button
		class="interval-btn"
		class:is-active={interval === 'month'}
		onclick={() => (interval = 'month')}
	>
		{m.billing_interval_monthly()}
	</button>
	<button
		class="interval-btn"
		class:is-active={interval === 'year'}
		onclick={() => (interval = 'year')}
	>
		{m.billing_interval_annual()}
		<span class="interval-save">{m.billing_interval_save()}</span>
	</button>
</div>

<div class="price-grid">
	{#each PLANS as plan}
		{@const isCurrent = plan.id === currentPlan}
		{@const isCheckoutLoading = checkoutLoading === plan.id}
		{@const isPortalDowngrade = plan.id === 'free' && !isCurrent}
		{@const isThisLoading = isCheckoutLoading || (isPortalDowngrade && portalLoading)}
		{@const isScheduledFree = plan.id === 'free' && pendingCancel && !isCurrent}
		{@const isScheduledDowngrade = pendingDowngrade && plan.id === pendingPlanKey && !isCurrent}
		{@const isScheduled = isScheduledFree || isScheduledDowngrade}
		{@const scheduledDate = isScheduledDowngrade ? pendingDowngradeDate : periodEnd}
		{@const showEnds = isCurrent && (pendingCancel || pendingDowngrade)}
		<div class="price-card" class:is-featured={plan.featured} class:is-current={isCurrent}>
			{#if plan.featured}
				<div class="price-badge">{m.billing_badge_popular()}</div>
			{/if}
			{#if isCurrent}
				<div class="current-badge">{m.billing_badge_current()}</div>
			{:else if isScheduled}
				<div class="current-badge current-badge--scheduled">{m.billing_badge_scheduled()}</div>
			{/if}

			<div class="price-card__name">{plan.name}</div>
			<div class="price-card__desc">{plan.desc}</div>
			<div class="price-card__price">
				<b>{plan.price}</b>
				<span>{plan.period}</span>
			</div>
			{#if showEnds}
				<div class="price-card__ends">{m.billing_card_ends({ date: periodEnd })}</div>
			{/if}

			<button
				class="btn"
				class:btn-gradient={!isCurrent && !isScheduled && plan.featured}
				class:btn-ink={!isCurrent && !plan.featured && !isPortalDowngrade}
				class:btn-secondary={isCurrent || isPortalDowngrade || isScheduled}
				disabled={isCurrent || isScheduled || checkoutLoading !== null || portalLoading}
				onclick={() => startCheckout(plan.id)}
				style="width:100%;margin:16px 0"
			>
				{#if isThisLoading}
					<Loader size={14} class="spin" />
					{m.billing_portal_loading()}
				{:else if isCurrent}
					{m.billing_cta_current()}
				{:else if isScheduled}
					{m.billing_cta_scheduled({ date: scheduledDate })}
				{:else if isPortalDowngrade}
					{m.billing_cta_downgrade()}
				{:else}
					{m.billing_cta_switch({ name: plan.name })}
				{/if}
			</button>

			<ul class="price-feats">
				{#each plan.features as feat}
					<li>
						<Check size={15} class="ic" />
						{feat}
					</li>
				{/each}
			</ul>
		</div>
	{/each}
</div>

<div class="billing-trust">
	<div class="billing-trust__item">
		<strong>{m.billing_trust_codes_title()}</strong>
		<span>{m.billing_trust_codes_body()}</span>
	</div>
	<div class="billing-trust__item">
		<strong>{m.billing_trust_safe_title()}</strong>
		<span>{m.billing_trust_safe_body()}</span>
	</div>
	<div class="billing-trust__item">
		<strong>{m.billing_trust_lock_title()}</strong>
		<span>{m.billing_trust_lock_body({ price: LIFETIME_LOCK_PRICE })}</span>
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

	.app-topbar {
		display: flex;
		align-items: flex-start;
		justify-content: space-between;
		gap: 12px;
		margin-bottom: 24px;
	}

	/* Checkout return banners */
	.billing-banner {
		display: flex;
		align-items: center;
		gap: 10px;
		padding: 12px 16px;
		border-radius: var(--r-md);
		font-size: 13px;
		font-weight: 500;
		margin-bottom: 16px;
		border: 1px solid transparent;
	}
	.billing-banner--success {
		background: var(--success-subtle, #f0faf4);
		border-color: rgba(22, 163, 74, 0.2);
		color: var(--success, #16a34a);
	}
	.billing-banner--cancel {
		background: var(--warning-subtle);
		border-color: rgba(199, 122, 10, 0.2);
		color: var(--warning);
	}
	.billing-banner :global(.ic) {
		flex-shrink: 0;
	}
	.billing-banner span {
		flex: 1;
	}
	.billing-banner__close {
		background: none;
		border: none;
		cursor: pointer;
		font-size: 16px;
		line-height: 1;
		padding: 2px 4px;
		color: inherit;
		opacity: 0.6;
		border-radius: var(--r-xs);
	}
	.billing-banner__close:hover {
		opacity: 1;
	}

	.billing-notice {
		display: flex;
		align-items: center;
		gap: 8px;
		padding: 11px 16px;
		background: var(--warning-subtle);
		border: 1px solid rgba(199, 122, 10, 0.2);
		border-radius: var(--r-md);
		font-size: 13px;
		color: var(--warning);
		font-weight: 500;
		margin-bottom: 24px;
	}
	.billing-notice--error {
		background: var(--danger-subtle);
		border-color: rgba(200, 50, 75, 0.2);
		color: var(--danger);
	}
	/* Pending cancellation / downgrade-to-free banner */
	.billing-notice--pending {
		align-items: center;
		justify-content: space-between;
		gap: 16px;
		padding: 14px 16px;
	}
	.billing-pending__text {
		display: flex;
		flex-direction: column;
		gap: 3px;
		line-height: 1.4;
	}
	.billing-pending__text strong {
		font-weight: 700;
	}
	.billing-pending__cta {
		flex-shrink: 0;
	}
	.sub-status__badge--ending {
		background: var(--warning-subtle);
		color: var(--warning);
	}
	.current-badge--scheduled {
		color: var(--warning);
		background: var(--warning-subtle);
		border-color: rgba(199, 122, 10, 0.3);
	}
	.price-card__ends {
		font-size: 12px;
		font-weight: 600;
		color: var(--warning);
		margin-top: 4px;
	}
	@media (max-width: 560px) {
		.billing-notice--pending {
			flex-direction: column;
			align-items: flex-start;
		}
	}
	.billing-notice__dot {
		width: 7px;
		height: 7px;
		border-radius: 50%;
		background: currentColor;
		flex-shrink: 0;
	}

	/* Subscription status strip */
	.sub-status {
		display: flex;
		align-items: center;
		gap: 12px;
		padding: 10px 16px;
		background: var(--bg-surface);
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-md);
		margin-bottom: 20px;
		font-size: 13px;
	}
	.sub-status__badge {
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		padding: 3px 9px;
		border-radius: var(--r-pill);
		background: var(--bg-muted);
		color: var(--fg-3);
	}
	.sub-status__badge--active {
		background: var(--success-subtle, #f0faf4);
		color: var(--success, #16a34a);
	}
	.sub-status__detail {
		color: var(--fg-2);
	}

	/* Interval toggle */
	.interval-toggle {
		display: flex;
		align-items: center;
		gap: 4px;
		padding: 4px;
		background: var(--bg-sunken);
		border-radius: var(--r-md);
		width: fit-content;
		margin-bottom: 24px;
	}
	.interval-btn {
		display: flex;
		align-items: center;
		gap: 7px;
		padding: 7px 16px;
		border: none;
		background: transparent;
		border-radius: calc(var(--r-md) - 3px);
		font-size: 13px;
		font-weight: 500;
		color: var(--fg-2);
		cursor: pointer;
		transition: background 0.1s, color 0.1s;
	}
	.interval-btn.is-active {
		background: var(--bg-surface);
		color: var(--ink);
		box-shadow: 0 1px 3px rgba(0,0,0,0.08);
	}
	.interval-save {
		font-size: 10px;
		font-weight: 700;
		letter-spacing: 0.05em;
		text-transform: uppercase;
		color: var(--success, #16a34a);
		background: var(--success-subtle, #f0faf4);
		padding: 2px 6px;
		border-radius: var(--r-pill);
	}

	.price-grid {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 16px;
		margin-bottom: 40px;
	}

	.price-card {
		background: var(--bg-surface);
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-xl);
		padding: 26px 24px;
		display: flex;
		flex-direction: column;
		position: relative;
	}
	.price-card.is-featured {
		border-color: transparent;
		box-shadow: var(--shadow-lg);
	}
	.price-card.is-featured::before {
		content: '';
		position: absolute;
		inset: 0;
		border-radius: var(--r-xl);
		padding: 1.5px;
		background: var(--gradient-brand);
		-webkit-mask: linear-gradient(#fff 0 0) content-box, linear-gradient(#fff 0 0);
		-webkit-mask-composite: xor;
		mask-composite: exclude;
		pointer-events: none;
	}
	.price-card.is-current {
		background: var(--bg-sunken);
	}

	.price-badge {
		position: absolute;
		top: -11px;
		left: 24px;
		font-size: 10px;
		font-weight: 700;
		letter-spacing: 0.08em;
		text-transform: uppercase;
		color: #fff;
		background: var(--gradient-brand);
		padding: 4px 11px;
		border-radius: var(--r-pill);
	}
	.current-badge {
		position: absolute;
		top: -11px;
		right: 24px;
		font-size: 10px;
		font-weight: 700;
		letter-spacing: 0.08em;
		text-transform: uppercase;
		color: var(--fg-3);
		background: var(--bg-muted);
		border: 1px solid var(--border-default);
		padding: 4px 11px;
		border-radius: var(--r-pill);
	}

	.price-card__name {
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
		margin-bottom: 4px;
	}
	.price-card__desc {
		font-size: 13px;
		color: var(--fg-3);
		min-height: 34px;
		line-height: 1.4;
	}
	.price-card__price {
		display: flex;
		align-items: baseline;
		gap: 5px;
		margin: 8px 0 0;
	}
	.price-card__price b {
		font-size: 38px;
		font-weight: 600;
		color: var(--ink);
		font-family: var(--font-display);
		letter-spacing: -0.01em;
	}
	.price-card__price span {
		font-size: 13px;
		color: var(--fg-3);
	}

	.price-feats {
		list-style: none;
		padding: 0;
		margin: 0;
		display: flex;
		flex-direction: column;
		gap: 10px;
	}
	.price-feats li {
		display: flex;
		align-items: flex-start;
		gap: 9px;
		font-size: 13px;
		color: var(--fg-2);
		line-height: 1.4;
	}
	.price-feats li :global(.ic) {
		color: var(--accent);
		flex-shrink: 0;
		margin-top: 1px;
	}

	.billing-trust {
		display: grid;
		grid-template-columns: repeat(3, 1fr);
		gap: 16px;
		padding: 24px;
		background: var(--bg-surface);
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-xl);
	}
	.billing-trust__item {
		display: flex;
		flex-direction: column;
		gap: 4px;
	}
	.billing-trust__item strong {
		font-size: 14px;
		font-weight: 600;
		color: var(--ink);
	}
	.billing-trust__item span {
		font-size: 13px;
		color: var(--fg-3);
		line-height: 1.4;
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}

	@media (max-width: 900px) {
		.price-grid {
			grid-template-columns: repeat(2, 1fr);
		}
		.billing-trust {
			grid-template-columns: 1fr;
		}
	}
	@media (max-width: 560px) {
		.price-grid {
			grid-template-columns: 1fr;
		}
	}
</style>
