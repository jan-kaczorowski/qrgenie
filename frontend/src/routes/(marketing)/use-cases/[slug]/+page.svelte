<script lang="ts">
	import { page } from '$app/stores';
	import { ArrowRight, Check, Users, UtensilsCrossed, CalendarDays, Receipt, Building2 } from '@lucide/svelte';
	import { QR_TYPES } from '$qr/schema';
	import { BRAND } from '$lib/config/brand';

	type UseCaseSlug = 'agencies' | 'restaurants' | 'events' | 'invoices';

	interface UseCase {
		title: string;
		headline: string;
		sub: string;
		eyebrow: string;
		icon: any;
		heroColor: string;
		benefits: string[];
		types: string[];
		quote?: { text: string; author: string; role: string };
	}

	const USE_CASES: Record<UseCaseSlug, UseCase> = {
		agencies: {
			title: 'Agencies',
			headline: 'Manage QR campaigns for every client — from one dashboard.',
			sub: 'Create, brand, and hand off dynamic QR codes to clients. Track every scan across all campaigns. White-label reports in one click.',
			eyebrow: 'For design & marketing agencies',
			icon: Building2,
			heroColor: 'var(--gradient-deep)',
			benefits: [
				'Client folders keep each account separate',
				'Branded PDF reports to impress clients',
				'Bulk CSV creation for large print runs',
				'Custom domain for short links',
				'Manage up to 150 dynamic codes per workspace'
			],
			types: ['url', 'pdf', 'menu', 'event', 'links'],
			quote: {
				text: `We switched from a competitor after they killed our client's restaurant menu codes mid-campaign. ${BRAND.name}'s safe mode gave us the guarantee we needed.`,
				author: 'Marta K.',
				role: 'Creative Director, Northbridge Studio'
			}
		},
		restaurants: {
			title: 'Restaurants',
			headline: 'Update your menu once. Every table keeps working.',
			sub: 'Print table cards once, update prices and dishes any time from your phone. A hosted menu page loads in under a second on any device.',
			eyebrow: 'For restaurants & cafés',
			icon: UtensilsCrossed,
			heroColor: 'linear-gradient(135deg, #00D292 0%, #01B5B1 100%)',
			benefits: [
				'Hosted menu page — no website needed',
				'Update prices and dishes without reprinting',
				'Schedule seasonal menu swaps',
				'Track which codes get the most scans',
				'No app required for customers'
			],
			types: ['menu', 'url', 'pdf', 'vcard'],
			quote: {
				text: "We used to reprint the table cards every month. Now we update the menu on Tuesday morning and it's live by lunch.",
				author: 'Tomasz B.',
				role: 'Owner, Café Lumière'
			}
		},
		events: {
			title: 'Events',
			headline: 'Print once. Update the details as they change.',
			sub: 'Event posters and tickets with QR codes that still work even if the venue changes, the time shifts, or registration fills up.',
			eyebrow: 'For event organisers',
			icon: CalendarDays,
			heroColor: 'linear-gradient(135deg, #01B5B1 0%, #0066F8 100%)',
			benefits: [
				'Schedule redirects ahead of the event date',
				'Point to registration, live stream, or recap after',
				'Track scans over time and by location',
				'Add-to-calendar QR encodes all event details',
				'Works on posters, tickets, badges, and swag'
			],
			types: ['event', 'url', 'links', 'pdf'],
			quote: {
				text: 'Venue changed 48 hours before the conference. We updated 3,000 printed lanyards with one click.',
				author: 'Anna R.',
				role: 'Event Manager, Spring Launch Night'
			}
		},
		invoices: {
			title: 'Invoices & Payments',
			headline: 'Bank-transfer QR on every invoice. Paid faster.',
			sub: 'Add a SEPA-standard QR code to PDF invoices. Clients scan with their banking app and the transfer is pre-filled — no IBAN typos, no chasing.',
			eyebrow: 'For freelancers & small businesses',
			icon: Receipt,
			heroColor: 'linear-gradient(135deg, #0176E4 0%, #005DF5 100%)',
			benefits: [
				'SEPA-compliant EPC QR, scannable by all EU banking apps',
				'Pre-fills IBAN, amount, and reference automatically',
				'Works as static — no subscription needed',
				'Embed in PDF invoices or print on paper',
				'Also works as a stand-alone payment page'
			],
			types: ['payment', 'vcard', 'url'],
			quote: {
				text: 'Since adding the QR to my invoices, average payment time dropped from 12 days to 4. Clients just scan and go.',
				author: 'Piotr W.',
				role: 'Freelance Consultant'
			}
		}
	};

	const slug = $derived($page.params.slug as UseCaseSlug);
	const useCase = $derived(USE_CASES[slug] ?? USE_CASES.restaurants);
	const relevantTypes = $derived(QR_TYPES.filter((t) => useCase.types.includes(t.id)));
</script>

<svelte:head>
	<title>{BRAND.name} for {useCase.title} — QR codes for real business</title>
	<meta name="description" content={useCase.sub} />
</svelte:head>

<!-- Hero -->
<section class="hero" style="padding:80px 0 96px">
	<div class="container">
		<div style="max-width:680px">
			<span class="eyebrow"><span class="bar"></span> {useCase.eyebrow}</span>
			<h1 class="hero__headline" style="font-size:60px;max-width:18ch">{useCase.headline}</h1>
			<p class="hero__sub">{useCase.sub}</p>
			<div class="hero__row">
				<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
					Create free QR code <ArrowRight class="ic" />
				</a>
				<a class="btn btn-secondary btn-lg" href="/pricing">See pricing</a>
			</div>
		</div>
	</div>
</section>

<!-- Benefits -->
<div class="strip">
	<div class="container strip__inner">
		<span class="strip__lbl">{useCase.title} trust {BRAND.name}</span>
		<div class="strip__stats">
			<div class="strip__stat"><b>2.4M+</b><span>QR codes generated</span></div>
			<div class="strip__stat"><b>180+</b><span>countries</span></div>
			<div class="strip__stat"><b>99.99%</b><span>uptime</span></div>
			<div class="strip__stat"><b>Free</b><span>to start</span></div>
		</div>
	</div>
</div>

<section class="section">
	<div class="container">
		<div class="split">
			<div class="split__copy">
				<span class="eyebrow"><span class="bar"></span> Why {useCase.title.toLowerCase()} choose {BRAND.name}</span>
				<h3>Everything you need, nothing you don't.</h3>
				<div class="checklist">
					{#each useCase.benefits as benefit}
						<div class="checklist__item">
							<Check class="ic" /> {benefit}
						</div>
					{/each}
				</div>
				<a class="btn btn-ink btn-lg" href="/signup" style="margin-top:8px">
					Start for free <ArrowRight class="ic" />
				</a>
			</div>
			<div class="split__visual">
				{#if useCase.quote}
					<div style="background:var(--bg-inverse);border-radius:var(--r-xl);padding:36px;color:#fff;position:relative">
						<div style="font-size:48px;line-height:1;color:rgba(255,255,255,0.15);font-family:var(--font-display);margin-bottom:16px">"</div>
						<p style="font-size:17px;color:rgba(255,255,255,0.85);line-height:1.6;margin:0 0 24px;max-width:none;font-style:italic">{useCase.quote.text}</p>
						<div style="display:flex;align-items:center;gap:12px">
							<div style="width:40px;height:40px;border-radius:50%;background:var(--gradient-brand);display:flex;align-items:center;justify-content:center;color:#fff;font-size:16px;font-weight:600">
								{useCase.quote.author[0]}
							</div>
							<div>
								<div style="font-size:14px;font-weight:600;color:#fff">{useCase.quote.author}</div>
								<div style="font-size:12px;color:rgba(255,255,255,0.5)">{useCase.quote.role}</div>
							</div>
						</div>
					</div>
				{/if}
			</div>
		</div>
	</div>
</section>

<!-- Relevant QR types -->
<section class="section-tight" style="background:rgba(255,255,255,0.5);border-top:1px solid var(--border-subtle);border-bottom:1px solid var(--border-subtle);padding:56px 0">
	<div class="container">
		<div class="section-head center" style="margin-bottom:36px">
			<span class="eyebrow"><span class="bar"></span> QR types for {useCase.title.toLowerCase()}</span>
			<h2 class="section-head__title">The formats that matter for your use case</h2>
		</div>
		<div class="type-grid" style="grid-template-columns:repeat({Math.min(relevantTypes.length, 5)},1fr)">
			{#each relevantTypes as qrType}
				<a
					class="type-card {qrType.dynamic ? 'is-dynamic' : ''}"
					href="/qr-code-generator/{qrType.id}"
					style="text-decoration:none"
				>
					{#if qrType.dynamic}
						<span class="type-pill">Dynamic</span>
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
		<h2>Ready to create QR codes that <span class="g">keep working?</span></h2>
		<p>Free forever for static codes. No credit card required to start.</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				Create free QR code <ArrowRight class="ic" />
			</a>
			<a class="btn btn-ghost-on-dark btn-lg" href="/pricing">View pricing</a>
		</div>
	</div>
</section>
