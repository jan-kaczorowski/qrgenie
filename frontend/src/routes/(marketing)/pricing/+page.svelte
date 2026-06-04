<script lang="ts">
	import { Check, Plus } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';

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
			a: 'A one-time €49 fee per code that guarantees the redirect works forever, even if you cancel your subscription. Designed for packaging, signage, and high-stakes print materials.',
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
			<div class="price-card">
				<div class="price-card__name">Free</div>
				<div class="price-card__desc">For one-off codes and trying things out.</div>
				<div class="price-card__price"><b>€0</b><span>/forever</span></div>
				<a class="btn btn-secondary" href="/signup">Start free</a>
				<ul class="price-feats">
					<li><Check class="ic" /> Unlimited static codes</li>
					<li><Check class="ic" /> PNG &amp; SVG export</li>
					<li><Check class="ic" /> Basic customization</li>
					<li><Check class="ic" /> 2 dynamic codes</li>
				</ul>
			</div>
			<div class="price-card">
				<div class="price-card__name">Starter</div>
				<div class="price-card__desc">For freelancers and tiny businesses.</div>
				<div class="price-card__price"><b>€7</b><span>/month</span></div>
				<a class="btn btn-secondary" href="/signup">Choose Starter</a>
				<ul class="price-feats">
					<li><Check class="ic" /> 5 dynamic codes</li>
					<li><Check class="ic" /> 1 hosted landing page</li>
					<li><Check class="ic" /> Basic analytics</li>
					<li><Check class="ic" /> Editable destinations</li>
					<li><Check class="ic" /> Email support</li>
				</ul>
			</div>
			<div class="price-card is-featured">
				<span class="price-badge">Most popular</span>
				<div class="price-card__name">Business</div>
				<div class="price-card__desc">For teams running real print campaigns.</div>
				<div class="price-card__price"><b>€19</b><span>/month</span></div>
				<a class="btn btn-gradient" href="/signup">Choose Business</a>
				<ul class="price-feats">
					<li><Check class="ic" /> 30 dynamic codes</li>
					<li><Check class="ic" /> 10 landing pages</li>
					<li><Check class="ic" /> Full analytics &amp; CSV</li>
					<li><Check class="ic" /> Menu, vCard, payment pages</li>
					<li><Check class="ic" /> Campaigns &amp; folders</li>
					<li><Check class="ic" /> Priority support</li>
				</ul>
			</div>
			<div class="price-card">
				<div class="price-card__name">Agency</div>
				<div class="price-card__desc">For studios managing many clients.</div>
				<div class="price-card__price"><b>€49</b><span>/month</span></div>
				<a class="btn btn-secondary" href="/signup">Choose Agency</a>
				<ul class="price-feats">
					<li><Check class="ic" /> 150 dynamic codes</li>
					<li><Check class="ic" /> Client folders &amp; roles</li>
					<li><Check class="ic" /> Branded PDF reports</li>
					<li><Check class="ic" /> Custom domain</li>
					<li><Check class="ic" /> Bulk CSV creation</li>
					<li><Check class="ic" /> Dedicated support</li>
				</ul>
			</div>
		</div>
	</div>
</section>

<!-- Lifetime lock add-on -->
<section class="section-tight" style="background:rgba(255,255,255,0.6);border-top:1px solid var(--border-subtle);border-bottom:1px solid var(--border-subtle)">
	<div class="container" style="max-width:680px;text-align:center">
		<span class="eyebrow"><span class="bar"></span> Add-on</span>
		<h3 style="font-size:28px;font-weight:600;color:var(--ink);margin:14px 0 12px;letter-spacing:-0.02em">Lifetime redirect lock</h3>
		<p style="font-size:16px;color:var(--fg-2);max-width:52ch;margin:0 auto 24px">
			Pay once — €49 per code — to guarantee a dynamic code's redirect works forever, even if you
			cancel. Built for packaging, outdoor signage, and high-stakes printed materials.
		</p>
		<div style="font-size:36px;font-weight:600;color:var(--ink);font-family:var(--font-display);letter-spacing:-0.01em;margin-bottom:20px">€49 <span style="font-size:14px;color:var(--fg-3);font-family:var(--font-sans);font-weight:400">one-time per code</span></div>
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
