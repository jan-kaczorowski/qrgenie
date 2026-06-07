<script lang="ts">
	import { Check, Plus } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';

	const faqItems = [
		{
			q: 'Will my QR code stop working if I cancel?',
			a: 'No. Static codes never expire. Dynamic codes keep redirecting to their last destination in safe mode after you cancel — editing and analytics simply pause until you reactivate.',
			open: true
		},
		{
			q: 'Can I change plans at any time?',
			a: 'Yes. Upgrade or downgrade at any time. If you downgrade, existing dynamic codes above your new plan limit enter safe mode — they keep redirecting but can\'t be edited until you reactivate.',
			open: false
		},
		{
			q: 'Is there a free trial?',
			a: 'The Free plan is unlimited for static codes and includes 2 dynamic codes — no credit card required. It\'s not a trial; it\'s just free.',
			open: false
		},
		{
			q: 'What is the lifetime redirect lock?',
			a: `A one-time ${LIFETIME_LOCK_PRICE} fee per code that guarantees the redirect works forever, even if you cancel your subscription. Designed for packaging, signage, and high-stakes print materials.`,
			open: false
		}
	];

	let openFaqIndex = $state(0);

	function toggleFaq(index: number) {
		openFaqIndex = openFaqIndex === index ? -1 : index;
	}
</script>

<svelte:head>
	<title>Pricing — {BRAND.name}</title>
	<meta name="description" content="Simple, honest pricing. Start free, upgrade when you need editable codes. Cancel any time — your codes keep working." />
</svelte:head>

<section class="section" style="padding-bottom:48px">
	<div class="container">
		<div class="section-head center">
			<span class="eyebrow"><span class="bar"></span> Simple, honest pricing</span>
			<h1 class="section-head__title" style="font-size:52px">Plans that scale with your campaigns</h1>
			<p class="section-head__sub">
				Start free, no card. Upgrade when a printed code needs to be editable. Cancel any time —
				your codes keep redirecting.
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
		<span class="eyebrow"><span class="bar"></span> Add-on</span>
		<h3 style="font-size:28px;font-weight:600;color:var(--ink);margin:14px 0 12px;letter-spacing:-0.02em">Lifetime redirect lock</h3>
		<p style="font-size:16px;color:var(--fg-2);max-width:52ch;margin:0 auto 24px">
			Pay once — {LIFETIME_LOCK_PRICE} per code — to guarantee a dynamic code's redirect works forever, even if you
			cancel. Built for packaging, outdoor signage, and high-stakes printed materials.
		</p>
		<div style="font-size:36px;font-weight:600;color:var(--ink);font-family:var(--font-display);letter-spacing:-0.01em;margin-bottom:20px">{LIFETIME_LOCK_PRICE} <span style="font-size:14px;color:var(--fg-3);font-family:var(--font-sans);font-weight:400">one-time per code</span></div>
		<a class="btn btn-ink btn-lg" href="/signup">Get started</a>
	</div>
</section>

<!-- FAQ -->
<section class="section-tight" style="padding-bottom:80px">
	<div class="container">
		<div class="section-head center" style="margin-bottom:40px">
			<span class="eyebrow"><span class="bar"></span> Good questions</span>
			<h2 class="section-head__title">Common pricing questions</h2>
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
						{item.q}
						<Plus class="ic" />
					</div>
					<div class="faq__a" style="max-height:{openFaqIndex === i ? '400px' : '0px'}">
						<p>{item.a}</p>
					</div>
				</div>
			{/each}
		</div>
	</div>
</section>
