<script lang="ts">
	import { authStore } from '$stores/auth.svelte';
	import { Check } from '@lucide/svelte';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';

	let currentPlan = $derived(authStore.user?.plan ?? 'free');
</script>

<div class="app-topbar">
	<div>
		<h1 class="page-title">Billing & Plans</h1>
		<p class="page-sub">Choose the plan that fits your needs. No surprise expiry, ever.</p>
	</div>
</div>

<div class="billing-notice">
	<span class="billing-notice__dot"></span>
	Payment processing is not yet available. This is a UI preview of the plan structure.
</div>

<div class="price-grid">
	{#each PLANS as plan}
		<div class="price-card" class:is-featured={plan.featured} class:is-current={plan.id === currentPlan}>
			{#if plan.featured}
				<div class="price-badge">Most popular</div>
			{/if}
			{#if plan.id === currentPlan}
				<div class="current-badge">Your plan</div>
			{/if}

			<div class="price-card__name">{plan.name}</div>
			<div class="price-card__desc">{plan.desc}</div>
			<div class="price-card__price">
				<b>{plan.price}</b>
				<span>{plan.period}</span>
			</div>

			<button
				class="btn"
				class:btn-gradient={plan.id !== currentPlan && plan.featured}
				class:btn-ink={plan.id !== currentPlan && !plan.featured}
				class:btn-secondary={plan.id === currentPlan}
				disabled={plan.id === currentPlan}
				style="width:100%;margin:16px 0"
			>
				{plan.id === currentPlan ? 'Current plan' : `Switch to ${plan.name}`}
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
		<strong>Codes never expire</strong>
		<span>Static codes work forever, no strings attached.</span>
	</div>
	<div class="billing-trust__item">
		<strong>Safe mode on cancellation</strong>
		<span>Dynamic codes keep redirecting even if you cancel.</span>
	</div>
	<div class="billing-trust__item">
		<strong>Lifetime redirect lock</strong>
		<span>One-time {LIFETIME_LOCK_PRICE} per code. Guaranteed forever.</span>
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
	.billing-notice__dot {
		width: 7px;
		height: 7px;
		border-radius: 50%;
		background: var(--warning);
		flex-shrink: 0;
	}

	.price-grid {
		display: grid;
		grid-template-columns: repeat(4, 1fr);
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

	@media (max-width: 900px) {
		.price-grid {
			grid-template-columns: repeat(2, 1fr);
		}
		.billing-trust {
			grid-template-columns: 1fr;
		}
	}
</style>
