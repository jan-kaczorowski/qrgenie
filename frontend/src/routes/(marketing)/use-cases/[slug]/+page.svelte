<script lang="ts">
	import { page } from '$app/stores';
	import { ArrowRight, Check, UtensilsCrossed, CalendarDays, Receipt, Building2 } from '@lucide/svelte';
	import { QR_TYPES } from '$qr/schema';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	type UseCaseSlug = 'agencies' | 'restaurants' | 'events' | 'invoices';

	interface UseCase {
		icon: any;
		heroColor: string;
		types: string[];
	}

	const USE_CASES: Record<UseCaseSlug, UseCase> = {
		agencies: {
			icon: Building2,
			heroColor: 'var(--gradient-deep)',
			types: ['url', 'pdf', 'menu', 'event', 'links']
		},
		restaurants: {
			icon: UtensilsCrossed,
			heroColor: 'linear-gradient(135deg, #00D292 0%, #01B5B1 100%)',
			types: ['menu', 'url', 'pdf', 'vcard']
		},
		events: {
			icon: CalendarDays,
			heroColor: 'linear-gradient(135deg, #01B5B1 0%, #0066F8 100%)',
			types: ['event', 'url', 'links', 'pdf']
		},
		invoices: {
			icon: Receipt,
			heroColor: 'linear-gradient(135deg, #0176E4 0%, #005DF5 100%)',
			types: ['payment', 'vcard', 'url']
		}
	};

	const slug = $derived($page.params.slug as UseCaseSlug);
	const useCase = $derived(USE_CASES[slug] ?? USE_CASES.restaurants);
	const relevantTypes = $derived(QR_TYPES.filter((t) => useCase.types.includes(t.id)));

	const title = $derived(m[`usecase_${slug}_title` as keyof typeof m]());
	const headline = $derived(m[`usecase_${slug}_headline` as keyof typeof m]());
	const sub = $derived(m[`usecase_${slug}_sub` as keyof typeof m]());
	const eyebrow = $derived(m[`usecase_${slug}_eyebrow` as keyof typeof m]());
	const quoteText = $derived(m[`usecase_${slug}_quote_text` as keyof typeof m]({ brand: BRAND.name }));
	const quoteAuthor = $derived(m[`usecase_${slug}_quote_author` as keyof typeof m]());
	const quoteRole = $derived(m[`usecase_${slug}_quote_role` as keyof typeof m]());
	const benefits = $derived([
		m[`usecase_${slug}_benefit_1` as keyof typeof m](),
		m[`usecase_${slug}_benefit_2` as keyof typeof m](),
		m[`usecase_${slug}_benefit_3` as keyof typeof m](),
		m[`usecase_${slug}_benefit_4` as keyof typeof m](),
		m[`usecase_${slug}_benefit_5` as keyof typeof m]()
	]);
</script>

<svelte:head>
	<title>{m.usecase_meta_title({ brand: BRAND.name, title })}</title>
	<meta name="description" content={m.usecase_meta_description({ description: sub })} />
</svelte:head>

<!-- Hero -->
<section class="hero" style="padding:80px 0 96px">
	<div class="container">
		<div style="max-width:680px">
			<span class="eyebrow"><span class="bar"></span> {eyebrow}</span>
			<h1 class="hero__headline" style="font-size:60px;max-width:18ch">{headline}</h1>
			<p class="hero__sub">{sub}</p>
			<div class="hero__row">
				<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
					{m.usecase_hero_cta_primary()} <ArrowRight class="ic" />
				</a>
				<a class="btn btn-secondary btn-lg" href="/pricing">{m.usecase_hero_cta_secondary()}</a>
			</div>
		</div>
	</div>
</section>

<!-- Benefits -->
<div class="strip">
	<div class="container strip__inner">
		<span class="strip__lbl">{m.usecase_strip_label({ title, brand: BRAND.name })}</span>
		<div class="strip__stats">
			<div class="strip__stat"><b>{m.usecase_strip_stat_codes_value()}</b><span>{m.usecase_strip_stat_codes_label()}</span></div>
			<div class="strip__stat"><b>{m.usecase_strip_stat_countries_value()}</b><span>{m.usecase_strip_stat_countries_label()}</span></div>
			<div class="strip__stat"><b>{m.usecase_strip_stat_uptime_value()}</b><span>{m.usecase_strip_stat_uptime_label()}</span></div>
			<div class="strip__stat"><b>{m.usecase_strip_stat_free_value()}</b><span>{m.usecase_strip_stat_free_label()}</span></div>
		</div>
	</div>
</div>

<section class="section">
	<div class="container">
		<div class="split">
			<div class="split__copy">
				<span class="eyebrow"><span class="bar"></span> {m.usecase_benefits_eyebrow({ title, brand: BRAND.name })}</span>
				<h3>{m.usecase_benefits_heading()}</h3>
				<div class="checklist">
					{#each benefits as benefit}
						<div class="checklist__item">
							<Check class="ic" /> {benefit}
						</div>
					{/each}
				</div>
				<a class="btn btn-ink btn-lg" href="/signup" style="margin-top:8px">
					{m.usecase_benefits_cta()} <ArrowRight class="ic" />
				</a>
			</div>
			<div class="split__visual">
				<div style="background:var(--bg-inverse);border-radius:var(--r-xl);padding:36px;color:#fff;position:relative">
					<div style="font-size:48px;line-height:1;color:rgba(255,255,255,0.15);font-family:var(--font-display);margin-bottom:16px">"</div>
					<p style="font-size:17px;color:rgba(255,255,255,0.85);line-height:1.6;margin:0 0 24px;max-width:none;font-style:italic">{quoteText}</p>
					<div style="display:flex;align-items:center;gap:12px">
						<div style="width:40px;height:40px;border-radius:50%;background:var(--gradient-brand);display:flex;align-items:center;justify-content:center;color:#fff;font-size:16px;font-weight:600">
							{quoteAuthor[0]}
						</div>
						<div>
							<div style="font-size:14px;font-weight:600;color:#fff">{quoteAuthor}</div>
							<div style="font-size:12px;color:rgba(255,255,255,0.5)">{quoteRole}</div>
						</div>
					</div>
				</div>
			</div>
		</div>
	</div>
</section>

<!-- Relevant QR types -->
<section class="section-tight" style="background:rgba(255,255,255,0.5);border-top:1px solid var(--border-subtle);border-bottom:1px solid var(--border-subtle);padding:56px 0">
	<div class="container">
		<div class="section-head center" style="margin-bottom:36px">
			<span class="eyebrow"><span class="bar"></span> {m.usecase_types_eyebrow({ title: title.toLowerCase() })}</span>
			<h2 class="section-head__title">{m.usecase_types_heading()}</h2>
		</div>
		<div class="type-grid" style="grid-template-columns:repeat({Math.min(relevantTypes.length, 5)},1fr)">
			{#each relevantTypes as qrType}
				<a
					class="type-card {qrType.dynamic ? 'is-dynamic' : ''}"
					href="/qr-code-generator/{qrType.id}"
					style="text-decoration:none"
				>
					{#if qrType.dynamic}
						<span class="type-pill">{m.usecase_type_pill_dynamic()}</span>
					{/if}
					<div class="type-card__ic">
						{#if qrType.icon === 'link'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>
						{:else if qrType.icon === 'file-text'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14.5 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7.5L14.5 2z"/><polyline points="14 2 14 8 20 8"/></svg>
						{:else if qrType.icon === 'utensils'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/></svg>
						{:else if qrType.icon === 'contact'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="16" height="20" x="4" y="2" rx="2"/><path d="M10 10.3c0-1 .8-1.8 1.8-1.8 1 0 1.7.8 1.7 1.8s-.8 2-1.8 2.8L10 14"/><path d="M12 18h.01"/></svg>
						{:else if qrType.icon === 'calendar'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="18" height="18" x="3" y="4" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
						{:else if qrType.icon === 'layout-list'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/><path d="M14 4h7"/><path d="M14 9h7"/><path d="M14 15h7"/><path d="M14 20h7"/></svg>
						{:else if qrType.icon === 'banknote'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="20" height="12" x="2" y="6" rx="2"/><circle cx="12" cy="12" r="2"/></svg>
						{:else}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/></svg>
						{/if}
					</div>
					<div class="type-card__name">{qrType.name}</div>
					<div class="type-card__tag">{qrType.tag}</div>
				</a>
			{/each}
		</div>
	</div>
</section>

<!-- CTA -->
<section class="final">
	<div class="container final__inner">
		<h2>{m.usecase_cta_heading_plain()}<span class="g">{m.usecase_cta_heading_emphasis()}</span></h2>
		<p>{m.usecase_cta_sub()}</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				{m.usecase_cta_primary()} <ArrowRight class="ic" />
			</a>
			<a class="btn btn-ghost-on-dark btn-lg" href="/pricing">{m.usecase_cta_secondary()}</a>
		</div>
	</div>
</section>
