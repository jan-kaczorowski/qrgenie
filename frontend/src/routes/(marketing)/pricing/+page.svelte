<script lang="ts">
	import { Check, Plus } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';
	import { m } from '$lib/paraglide/messages';

	const faqItems = [
		{ q: () => m.pricing_faq_q1(), a: () => m.pricing_faq_a1(), open: true },
		{ q: () => m.pricing_faq_q2(), a: () => m.pricing_faq_a2(), open: false },
		{ q: () => m.pricing_faq_q3(), a: () => m.pricing_faq_a3(), open: false },
		{
			q: () => m.pricing_faq_q4(),
			a: () => m.pricing_faq_a4({ price: LIFETIME_LOCK_PRICE }),
			open: false
		}
	];

	let openFaqIndex = $state(0);

	function toggleFaq(index: number) {
		openFaqIndex = openFaqIndex === index ? -1 : index;
	}
</script>

<svelte:head>
	<title>{m.pricing_head_title({ brand: BRAND.name })}</title>
	<meta name="description" content={m.pricing_head_description()} />
</svelte:head>

<section class="section" style="padding-bottom:48px">
	<div class="container">
		<div class="section-head center">
			<span class="eyebrow"><span class="bar"></span> {m.pricing_eyebrow()}</span>
			<h1 class="section-head__title" style="font-size:52px">{m.pricing_h1()}</h1>
			<p class="section-head__sub">
				{m.pricing_subtitle()}
			</p>
		</div>
		<div class="price-grid">
			{#each PLANS as plan}
				<div class="price-card" class:is-featured={plan.featured}>
					{#if plan.featured}
						<span class="price-badge">Most popular</span>
					{/if}
					<div class="price-card__name">{plan.name}</div>
					<div class="price-card__desc">{plan.desc}</div>
					<div class="price-card__price"><b>{plan.price}</b><span>{plan.period}</span></div>
					<a
						class="btn"
						class:btn-gradient={plan.featured}
						class:btn-secondary={!plan.featured}
						href="/signup"
					>
						{plan.id === 'free' ? 'Start free' : `Choose ${plan.name}`}
					</a>
					<ul class="price-feats">
						{#each plan.features as feat}
							<li><Check class="ic" /> {feat}</li>
						{/each}
					</ul>
				</div>
			{/each}
		</div>
	</div>
</section>

<!-- Lifetime lock add-on -->
<section class="section-tight" style="background:rgba(255,255,255,0.6);border-top:1px solid var(--border-subtle);border-bottom:1px solid var(--border-subtle)">
	<div class="container" style="max-width:680px;text-align:center">
		<span class="eyebrow"><span class="bar"></span> {m.pricing_addon_eyebrow()}</span>
		<h3 style="font-size:28px;font-weight:600;color:var(--ink);margin:14px 0 12px;letter-spacing:-0.02em">{m.pricing_addon_h3()}</h3>
		<p style="font-size:16px;color:var(--fg-2);max-width:52ch;margin:0 auto 24px">
			{m.pricing_addon_body({ price: LIFETIME_LOCK_PRICE })}
		</p>
		<div style="font-size:36px;font-weight:600;color:var(--ink);font-family:var(--font-display);letter-spacing:-0.01em;margin-bottom:20px">{LIFETIME_LOCK_PRICE} <span style="font-size:14px;color:var(--fg-3);font-family:var(--font-sans);font-weight:400">{m.pricing_addon_price_label()}</span></div>
		<a class="btn btn-ink btn-lg" href="/signup">{m.pricing_addon_cta()}</a>
	</div>
</section>

<!-- FAQ -->
<section class="section-tight" style="padding-bottom:80px">
	<div class="container">
		<div class="section-head center" style="margin-bottom:40px">
			<span class="eyebrow"><span class="bar"></span> {m.pricing_faq_eyebrow()}</span>
			<h2 class="section-head__title">{m.pricing_faq_h2()}</h2>
		</div>
		<div class="faq">
			{#each faqItems as item, i}
				<div class="faq__item {openFaqIndex === i ? 'is-open' : ''}">
					<div
						class="faq__q"
						onclick={() => toggleFaq(i)}
						role="button"
						tabindex="0"
						onkeydown={(e) => e.key === 'Enter' && toggleFaq(i)}
					>
						{item.q()}
						<Plus class="ic" />
					</div>
					<div class="faq__a" style="max-height:{openFaqIndex === i ? '400px' : '0px'}">
						<p>{item.a()}</p>
					</div>
				</div>
			{/each}
		</div>
	</div>
</section>
