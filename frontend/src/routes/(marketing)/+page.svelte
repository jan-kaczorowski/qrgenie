<script lang="ts">
	import { onMount } from 'svelte';
	import {
		ArrowRight,
		Play,
		Check,
		RefreshCw,
		History,
		CalendarClock,
		Pause,
		ShieldCheck,
		ArrowDown,
		TrendingUp,
		Map,
		Bell,
		Infinity as InfinityIcon,
		ArrowRightLeft,
		DownloadCloud,
		Lock,
		Plus
	} from '@lucide/svelte';
	import { createPreview, previewUpdateConfig, downloadUrl } from '$qr/preview';
	import { QR_TYPES, encodeValue } from '$qr/schema';
	import type { QrType, ModuleStyle } from '$types';
	import QrBuilder from '$components/marketing/QrBuilder.svelte';
	import { BRAND } from '$lib/config/brand';

	// ---- FAQ state ----
	const faqItems = [
		{
			q: 'Will my QR code stop working if I cancel?',
			a: 'No. Static codes never expire. Dynamic codes keep redirecting to their last destination in safe mode after you cancel — editing and analytics simply pause until you reactivate. You can also buy a lifetime redirect lock to guarantee a code forever.',
			open: true
		},
		{
			q: "What's the difference between static and dynamic codes?",
			a: "A static code encodes your content directly and can't be changed. A dynamic code points to a short link you control, so you can edit the destination, schedule changes, and track scans — all without reprinting the code.",
			open: false
		},
		{
			q: 'Do I need an account to download a QR code?',
			a: 'Not for basic static codes — generate, customize, and download PNG or SVG with no signup. You only create an account when you want a code you can edit after printing.',
			open: false
		},
		{
			q: 'Can I host a menu or business card page?',
			a: `Yes. Fill in a simple form and ${BRAND.name} renders a clean, fast mobile page — menu, vCard, PDF, event, or payment. No website or page builder required.`,
			open: false
		},
		{
			q: 'Will the same printed code work after I change the link?',
			a: 'Always. The printed pattern never changes for a dynamic code — only the destination behind it does. Update it as often as you like and every future scan follows the new link.',
			open: false
		}
	];

	let openFaqIndex = $state(0);

	function toggleFaq(index: number) {
		openFaqIndex = openFaqIndex === index ? -1 : index;
	}

	// ---- Chart data ----
	const chartVals = [38, 46, 41, 58, 52, 67, 61, 74, 69, 82, 77, 90, 85, 98];

	// ---- Decor SVG ----
	const systemMapSVG = `<svg viewBox="0 0 520 520" width="520" height="520" xmlns="http://www.w3.org/2000/svg">
		<defs><linearGradient id="dec" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#01B5B1"/><stop offset="1" stop-color="#0066F8"/></linearGradient></defs>
		<g fill="none" stroke="url(#dec)" stroke-width="1.4">
			<circle cx="120" cy="120" r="8"/><circle cx="380" cy="80" r="8"/><circle cx="260" cy="240" r="8"/><circle cx="120" cy="400" r="8"/><circle cx="420" cy="380" r="8"/>
			<path d="M128 122 L252 238"/><path d="M388 86 L268 238"/><path d="M260 248 L120 392"/><path d="M260 248 L412 374"/><path d="M128 400 L412 380"/>
			<rect x="80" y="80" width="80" height="80" rx="10"/><rect x="340" y="40" width="80" height="80" rx="10"/><rect x="220" y="200" width="80" height="80" rx="10"/><rect x="80" y="360" width="80" height="80" rx="10"/><rect x="380" y="340" width="80" height="80" rx="10"/>
		</g>
	</svg>`;

	// ---- Edit QR (mini) ----
	let editQrContainer: HTMLDivElement | null = $state(null);
	let editQrInstance: any = null;

	// ---- Pay QR (mini) ----
	let payQrContainer: HTMLDivElement | null = $state(null);
	let payQrInstance: any = null;

	// ---- Scroll reveal ----
	onMount(() => {
		// Init QRs async, no cleanup needed from those
		(async () => {
			if (editQrContainer) {
				editQrInstance = await createPreview({
					data: `https://${BRAND.domain}/r/abc123`,
					style: 'rounded',
					fg: 'gradient',
					size: 50
				});
				if (editQrInstance) editQrInstance.append(editQrContainer);
			}
			if (payQrContainer) {
				payQrInstance = await createPreview({
					data: 'BCD\n002\n1\nSCT\n\nNorthbridge Studio\nPL61109010140000071219814321\nEUR128.00\n\nINV-0418\n',
					style: 'square',
					fg: '#030A17',
					size: 88
				});
				if (payQrInstance) payQrInstance.append(payQrContainer);
			}
		})();

		// Scroll reveal. threshold:0 + a negative bottom rootMargin reveals each
		// section reliably as it enters the viewport (the old 0.12 threshold left
		// tall sections near the footer permanently hidden).
		const io = new IntersectionObserver(
			(entries) => {
				entries.forEach((e) => {
					if (e.isIntersecting) {
						e.target.classList.add('in');
						io.unobserve(e.target);
					}
				});
			},
			{ threshold: 0, rootMargin: '0px 0px -8% 0px' }
		);
		const revealEls = Array.from(document.querySelectorAll('.reveal'));
		revealEls.forEach((el) => io.observe(el));
		// Safety net: if anything is still hidden shortly after load (observer
		// edge cases, no-motion preferences), reveal it so no content is lost.
		const fallback = setTimeout(() => {
			revealEls.forEach((el) => el.classList.add('in'));
		}, 1500);

		return () => {
			io.disconnect();
			clearTimeout(fallback);
		};
	});
</script>

<svelte:head>
	<title>{BRAND.name} — QR codes that keep working</title>
	<meta name="description" content="Create beautiful static and dynamic QR codes, change where they point after they're printed, track every scan, and host clean mobile pages — all from one calm dashboard." />
</svelte:head>

<!-- ===================== HERO ===================== -->
<section class="hero">
	<div class="hero__decor" aria-hidden="true">{@html systemMapSVG}</div>
	<div class="container">
		<div class="hero__grid">
			<div class="hero__left">
				<span class="eyebrow"><span class="bar"></span> Dynamic QR platform for business</span>
				<h1 class="hero__headline">QR codes that <span class="g">keep working.</span></h1>
				<p class="hero__sub">
					Create beautiful static and dynamic QR codes, change where they point after they're
					printed, track every scan, and host clean mobile pages — all from one calm dashboard.
				</p>
				<div class="hero__row">
					<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
						Create QR code <ArrowRight class="ic" />
					</a>
					<button class="btn btn-secondary btn-lg">
						<Play class="ic" /> See dynamic demo
					</button>
				</div>
				<div class="hero__badges">
					<span class="hero__badge"><Check class="ic" /> No credit card required</span>
					<span class="hero__badge"><Check class="ic" /> Static codes never expire</span>
					<span class="hero__badge"><Check class="ic" /> Transparent cancellation policy</span>
				</div>
			</div>

			<!-- BUILDER CARD -->
			<QrBuilder />
		</div>
	</div>
</section>

<!-- ===================== TRUST STRIP ===================== -->
<div class="strip">
	<div class="container strip__inner">
		<span class="strip__lbl">Trusted for real-world print campaigns</span>
		<div class="strip__stats">
			<div class="strip__stat"><b>2.4M+</b><span>QR codes generated</span></div>
			<div class="strip__stat"><b>180+</b><span>countries scanning</span></div>
			<div class="strip__stat"><b>99.99%</b><span>redirect uptime</span></div>
			<div class="strip__stat"><b>4.9/5</b><span>average rating</span></div>
		</div>
	</div>
</div>

<!-- ===================== EDITABLE DYNAMIC QR ===================== -->
<section class="section" id="features">
	<div class="container">
		<div class="split reveal">
			<div class="split__copy">
				<span class="eyebrow"><span class="bar"></span> Editable after printing</span>
				<h3>Printed 5,000 flyers? Change the link, not the print run.</h3>
				<p>
					A dynamic QR code points to a destination you control. Update it any time — the printed
					code stays exactly the same, and every scan follows your latest link.
				</p>
				<div class="checklist">
					<div class="checklist__item">
						<RefreshCw class="ic" /> Edit the destination after the code is in the wild — no
						reprint.
					</div>
					<div class="checklist__item">
						<History class="ic" /> Full redirect history, so you always know where a code has
						pointed.
					</div>
					<div class="checklist__item">
						<CalendarClock class="ic" /> Schedule redirects for launches, seasons, or event days.
					</div>
					<div class="checklist__item">
						<Pause class="ic" /> Pause or unpause a code without losing it.
					</div>
				</div>
				<a class="btn btn-ink btn-lg" href="/static-vs-dynamic-qr">
					Explore dynamic codes <ArrowRight class="ic" />
				</a>
			</div>
			<div class="split__visual">
				<div class="editcard">
					<div class="editcard__top">
						<div class="editcard__qr">
							<div bind:this={editQrContainer} style="width:50px;height:50px;"></div>
						</div>
						<div class="editcard__meta">
							<div class="editcard__name">
								Spring menu — table tents <span class="tag-live">Dynamic</span>
							</div>
							<div class="editcard__sub">Printed Mar 4 · 1,280 scans · code unchanged</div>
						</div>
					</div>
					<div class="redirect-row">
						<div class="redirect-label">
							<span>Redirect destination</span><span>Updated just now</span>
						</div>
						<div class="redirect-old">{BRAND.domain}/menu/winter-2024.pdf</div>
						<div class="redirect-arrow"><ArrowDown style="width:16px;height:16px" /></div>
						<div class="redirect-new">
							<span>{BRAND.domain}/menu/spring-2025.pdf</span>
							<Check style="width:15px;height:15px" />
						</div>
					</div>
					<div class="editcard__foot">
						<ShieldCheck class="ic" /> Same printed code · live in under a second
					</div>
				</div>
			</div>
		</div>
	</div>
</section>

<!-- ===================== QR TYPE GRID ===================== -->
<section class="section-tight">
	<div class="container">
		<div class="section-head center reveal">
			<span class="eyebrow"><span class="bar"></span> One builder, every format</span>
			<h2 class="section-head__title">The QR types real businesses actually use</h2>
			<p class="section-head__sub">
				No 30-type junk drawer. Ten high-value formats — static or dynamic — each tuned for a real
				business job.
			</p>
		</div>
		<div class="type-grid reveal">
			{#each QR_TYPES as qrType}
				<a
					class="type-card {qrType.dynamic ? 'is-dynamic' : ''}"
					href="/qr-code-generator/{qrType.id}"
					style="text-decoration:none"
				>
					{#if qrType.dynamic}
						<span class="type-pill">Dynamic</span>
					{/if}
					<div class="type-card__ic">
						<!-- Inline SVG icons by lucide name -->
						{#if qrType.icon === 'link'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>
						{:else if qrType.icon === 'file-text'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14.5 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7.5L14.5 2z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><line x1="10" y1="9" x2="8" y2="9"/></svg>
						{:else if qrType.icon === 'utensils'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/></svg>
						{:else if qrType.icon === 'contact'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="16" height="20" x="4" y="2" rx="2"/><path d="M10 10.3c0-1 .8-1.8 1.8-1.8 1 0 1.7.8 1.7 1.8s-.8 2-1.8 2.8L10 14"/><path d="M12 18h.01"/></svg>
						{:else if qrType.icon === 'wifi'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/></svg>
						{:else if qrType.icon === 'message-circle'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m3 21 1.9-5.7a8.5 8.5 0 1 1 3.8 3.8z"/></svg>
						{:else if qrType.icon === 'calendar'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="18" height="18" x="3" y="4" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
						{:else if qrType.icon === 'layout-list'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/><path d="M14 4h7"/><path d="M14 9h7"/><path d="M14 15h7"/><path d="M14 20h7"/></svg>
						{:else if qrType.icon === 'banknote'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="20" height="12" x="2" y="6" rx="2"/><circle cx="12" cy="12" r="2"/><path d="M6 12h.01M18 12h.01"/></svg>
						{:else if qrType.icon === 'type'}
							<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 7 4 4 20 4 20 7"/><line x1="9" y1="20" x2="15" y2="20"/><line x1="12" y1="4" x2="12" y2="20"/></svg>
						{/if}
					</div>
					<div class="type-card__name">{qrType.name}</div>
					<div class="type-card__tag">{qrType.tag}</div>
				</a>
			{/each}
		</div>
	</div>
</section>

<!-- ===================== LIFECYCLE / TRUST (DARK) ===================== -->
<section class="section dark-section">
	<div class="hero__decor" aria-hidden="true" style="opacity:.05;right:-120px;top:40px">{@html systemMapSVG}</div>
	<div class="container">
		<div class="section-head reveal">
			<span class="eyebrow"><span class="bar"></span> The honest dynamic QR policy</span>
			<h2 class="section-head__title">What happens to my QR codes if I cancel?</h2>
			<p class="section-head__sub">
				The biggest fear with dynamic QR codes is that they die when a subscription ends. We answer
				it in plain language — on the page, not in the fine print.
			</p>
		</div>
		<div class="lifecycle reveal">
			<div class="life-states">
				<div class="life-state">
					<div class="life-state__ic ic-green">
						<InfinityIcon style="width:18px;height:18px" />
					</div>
					<div>
						<div class="life-state__title">Static codes never expire</div>
						<div class="life-state__body">
							A static QR is encoded once and belongs to you forever. Nothing we do can switch it
							off.
						</div>
					</div>
				</div>
				<div class="life-state">
					<div class="life-state__ic ic-blue">
						<ArrowRightLeft style="width:18px;height:18px" />
					</div>
					<div>
						<div class="life-state__title">Dynamic codes keep redirecting</div>
						<div class="life-state__body">
							If you cancel, your dynamic codes stay readable and keep pointing to their last
							destination in safe mode.
						</div>
					</div>
				</div>
				<div class="life-state">
					<div class="life-state__ic ic-amber">
						<DownloadCloud style="width:18px;height:18px" />
					</div>
					<div>
						<div class="life-state__title">Export anything, any time</div>
						<div class="life-state__body">
							Download your codes, destinations, and scan history whenever you like. No lock-in, no
							hostage data.
						</div>
					</div>
				</div>
			</div>
			<div class="lock-card">
				<div class="lock-card__ic">
					<Lock style="width:24px;height:24px;color:#fff" />
				</div>
				<h4>Lifetime redirect lock</h4>
				<p>
					Pay once to permanently guarantee a code's redirect — even if you cancel. Turn the
					market's biggest fear into a printed code you can trust on packaging and signage.
				</p>
				<div class="lock-card__price"><b>€49</b><span>one-time, per code</span></div>
				<button class="btn btn-on-dark btn-lg" style="width:100%">Lock a redirect forever</button>
			</div>
		</div>
	</div>
</section>

<!-- ===================== LANDING PAGES (PHONES) ===================== -->
<section class="section">
	<div class="container">
		<div class="section-head center reveal">
			<span class="eyebrow"><span class="bar"></span> Hosted business pages</span>
			<h2 class="section-head__title">The scan is the start, not the end</h2>
			<p class="section-head__sub">
				The value isn't the square — it's the mobile experience after it. Fill in a form, and QR
				Genie renders a clean, fast page. No website required.
			</p>
		</div>
		<div class="phones reveal">
			<!-- MENU -->
			<div class="phone">
				<div class="phone__device">
					<div class="phone__notch"></div>
					<div class="phone__screen">
						<div class="scr">
							<div class="scr__hero" style="background:var(--gradient-deep)">
								<h5>Café Lumière</h5>
								<p>Open today · 8:00 – 18:00</p>
							</div>
							<div class="scr__body">
								<span class="menu-cat">Breakfast</span>
								<div class="menu-item">
									<div>
										<div class="menu-item__n">Almond croissant</div>
										<div class="menu-item__d">Stone-baked, double almond</div>
									</div>
									<div class="menu-item__p">€4.20</div>
								</div>
								<div class="menu-item">
									<div>
										<div class="menu-item__n">Shakshuka</div>
										<div class="menu-item__d">Two eggs, harissa, sourdough</div>
									</div>
									<div class="menu-item__p">€9.50</div>
								</div>
								<span class="menu-cat">Coffee</span>
								<div class="menu-item">
									<div>
										<div class="menu-item__n">Flat white</div>
										<div class="menu-item__d">House blend, oat optional</div>
									</div>
									<div class="menu-item__p">€3.40</div>
								</div>
								<div class="menu-item">
									<div>
										<div class="menu-item__n">Cold brew</div>
										<div class="menu-item__d">18-hour steep</div>
									</div>
									<div class="menu-item__p">€3.90</div>
								</div>
							</div>
						</div>
					</div>
				</div>
				<div class="phone__label">Restaurant menu</div>
				<div class="phone__sub">Update prices without reprinting</div>
			</div>
			<!-- VCARD -->
			<div class="phone">
				<div class="phone__device">
					<div class="phone__notch"></div>
					<div class="phone__screen">
						<div class="scr">
							<div class="scr__body" style="padding-top:34px">
								<div class="vc-avatar">M</div>
								<div class="vc-name">Marta Kowalska</div>
								<div class="vc-role">Founder · Northbridge Studio</div>
								<div class="vc-row">
									<svg viewBox="0 0 24 24" class="ic" fill="none" stroke="currentColor" stroke-width="2" style="color:var(--accent)"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07A19.5 19.5 0 0 1 4.69 12 19.79 19.79 0 0 1 1.61 3.22 2 2 0 0 1 3.58 1h3a2 2 0 0 1 2 1.72c.127.96.361 1.903.7 2.81a2 2 0 0 1-.45 2.11L7.91 8.96a16 16 0 0 0 6.13 6.13l1.02-.92a2 2 0 0 1 2.11-.45c.907.339 1.85.573 2.81.7A2 2 0 0 1 22 16.92z"/></svg>
									<span>+48 600 120 340</span>
								</div>
								<div class="vc-row">
									<svg viewBox="0 0 24 24" class="ic" fill="none" stroke="currentColor" stroke-width="2" style="color:var(--accent)"><rect width="20" height="16" x="2" y="4" rx="2"/><path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7"/></svg>
									<span>marta@northbridge.co</span>
								</div>
								<div class="vc-row">
									<svg viewBox="0 0 24 24" class="ic" fill="none" stroke="currentColor" stroke-width="2" style="color:var(--accent)"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>
									<span>northbridge.co</span>
								</div>
								<div class="vc-row">
									<svg viewBox="0 0 24 24" class="ic" fill="none" stroke="currentColor" stroke-width="2" style="color:var(--accent)"><path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/></svg>
									<span>Warsaw, PL</span>
								</div>
								<button class="vc-cta">Save to contacts</button>
							</div>
						</div>
					</div>
				</div>
				<div class="phone__label">Digital business card</div>
				<div class="phone__sub">One tap to save the contact</div>
			</div>
			<!-- PAYMENT -->
			<div class="phone">
				<div class="phone__device">
					<div class="phone__notch"></div>
					<div class="phone__screen">
						<div class="scr">
							<div class="scr__body" style="padding-top:30px">
								<div class="pay-amt">€128.00</div>
								<div class="pay-to">Pay to Northbridge Studio</div>
								<div class="pay-row"><span>Invoice</span><b>#2025-0418</b></div>
								<div class="pay-row"><span>IBAN</span><b>PL61 1090 …4321</b></div>
								<div class="pay-row"><span>Reference</span><b>INV-0418</b></div>
								<div class="pay-row"><span>Due</span><b>Jun 14, 2025</b></div>
								<div class="pay-qr">
									<div bind:this={payQrContainer} style="width:88px;height:88px;"></div>
								</div>
								<div style="text-align:center;font-size:10.5px;color:var(--fg-4);margin-top:8px">
									Scan with your banking app
								</div>
							</div>
						</div>
					</div>
				</div>
				<div class="phone__label">Payment / invoice</div>
				<div class="phone__sub">Bank-transfer QR, copy-ready</div>
			</div>
		</div>
	</div>
</section>

<!-- ===================== ANALYTICS ===================== -->
<section
	id="analytics"
	class="section"
	style="background:rgba(255,255,255,0.5);border-top:1px solid var(--border-subtle);border-bottom:1px solid var(--border-subtle)"
>
	<div class="container">
		<div class="analytics reveal">
			<div class="analytics__copy">
				<span class="eyebrow"><span class="bar"></span> Campaign analytics</span>
				<h3
					style="font-size:38px;line-height:1.1;letter-spacing:-0.025em;font-weight:600;color:var(--ink);margin:16px 0 18px;text-wrap:balance"
				>
					Proof that your printed materials actually work
				</h3>
				<p
					style="font-size:17px;line-height:1.6;color:var(--fg-2);margin:0 0 22px;max-width:42ch"
				>
					Business-readable numbers, not a data science project. See which codes get scanned,
					where, on what device — and export it all to CSV.
				</p>
				<div class="checklist">
					<div class="checklist__item">
						<TrendingUp class="ic" /> Scans over time, by code and by campaign.
					</div>
					<div class="checklist__item">
						<Map class="ic" /> Country, city, and device breakdowns.
					</div>
					<div class="checklist__item">
						<Bell class="ic" /> Email &amp; Slack alerts when a campaign takes off.
					</div>
				</div>
			</div>
			<div class="dash">
				<div class="dash__bar">
					<span class="dash__dot"></span><span class="dash__dot"></span><span
						class="dash__dot"
					></span>
					<span class="dash__title">Spring campaign · last 14 days</span>
				</div>
				<div class="dash__body">
					<div class="dash__kpis">
						<div class="kpi">
							<div class="kpi__v">8,412</div>
							<div class="kpi__l">Total scans</div>
							<div class="kpi__d">▲ 23%</div>
						</div>
						<div class="kpi">
							<div class="kpi__v">6,109</div>
							<div class="kpi__l">Unique scans</div>
							<div class="kpi__d">▲ 18%</div>
						</div>
						<div class="kpi">
							<div class="kpi__v">73%</div>
							<div class="kpi__l">Mobile</div>
							<div class="kpi__d">iOS leads</div>
						</div>
					</div>
					<div class="chart">
						{#each chartVals as v}
							<span class="chart__bar" style="height:{v}%"></span>
						{/each}
					</div>
					<div class="chart-x">
						<span>Mar 1</span><span>Mar 4</span><span>Mar 7</span><span>Mar 10</span><span>Mar 14</span>
					</div>
					<div class="dash__split">
						<div>
							<div class="cust__label" style="margin-bottom:12px">Top countries</div>
							<div class="geo-row">
								<span class="geo-row__n">Poland</span>
								<span class="geo-row__track"><span class="geo-row__fill" style="width:78%"></span></span>
								<span class="geo-row__v">42%</span>
							</div>
							<div class="geo-row">
								<span class="geo-row__n">Germany</span>
								<span class="geo-row__track"><span class="geo-row__fill" style="width:48%"></span></span>
								<span class="geo-row__v">26%</span>
							</div>
							<div class="geo-row">
								<span class="geo-row__n">U.K.</span>
								<span class="geo-row__track"><span class="geo-row__fill" style="width:30%"></span></span>
								<span class="geo-row__v">16%</span>
							</div>
							<div class="geo-row">
								<span class="geo-row__n">Other</span>
								<span class="geo-row__track"><span class="geo-row__fill" style="width:28%"></span></span>
								<span class="geo-row__v">16%</span>
							</div>
						</div>
						<div>
							<div class="cust__label" style="margin-bottom:12px">Device mix</div>
							<div class="donut-wrap">
								<svg width="86" height="86" viewBox="0 0 42 42">
									<circle cx="21" cy="21" r="15.9" fill="none" stroke="var(--bg-muted)" stroke-width="6"></circle>
									<circle cx="21" cy="21" r="15.9" fill="none" stroke="var(--brand-blue)" stroke-width="6" stroke-dasharray="73 27" stroke-dashoffset="25"></circle>
									<circle cx="21" cy="21" r="15.9" fill="none" stroke="var(--brand-teal)" stroke-width="6" stroke-dasharray="20 80" stroke-dashoffset="-48"></circle>
								</svg>
								<div class="donut-legend">
									<div class="donut-legend__i">
										<span class="donut-legend__d" style="background:var(--brand-blue)"></span> Mobile 73%
									</div>
									<div class="donut-legend__i">
										<span class="donut-legend__d" style="background:var(--brand-teal)"></span> Tablet 20%
									</div>
									<div class="donut-legend__i">
										<span class="donut-legend__d" style="background:var(--bg-muted)"></span> Desktop 7%
									</div>
								</div>
							</div>
						</div>
					</div>
				</div>
			</div>
		</div>
	</div>
</section>

<!-- ===================== PRICING ===================== -->
<section class="section">
	<div class="container">
		<div class="section-head center reveal">
			<span class="eyebrow"><span class="bar"></span> Simple, honest pricing</span>
			<h2 class="section-head__title">Plans that scale with your campaigns</h2>
			<p class="section-head__sub">
				Start free, no card. Upgrade when a printed code needs to be editable. Cancel any time —
				your codes keep redirecting.
			</p>
		</div>
		<div class="price-grid reveal">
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
				</ul>
			</div>
		</div>
	</div>
</section>

<!-- ===================== FAQ ===================== -->
<section class="section-tight" style="padding-bottom:104px">
	<div class="container">
		<div class="section-head center reveal">
			<span class="eyebrow"><span class="bar"></span> Good questions</span>
			<h2 class="section-head__title">The things people ask before printing</h2>
		</div>
		<div class="faq reveal">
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

<!-- ===================== FINAL CTA ===================== -->
<section class="final">
	<div class="final__decor" aria-hidden="true">{@html systemMapSVG}</div>
	<div class="container final__inner">
		<h2>Make a QR code your business can <span class="g">trust.</span></h2>
		<p>
			Create one in seconds, make it editable when you're ready, and never lose control of a printed
			code again.
		</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				Create QR code <ArrowRight class="ic" />
			</a>
			<button class="btn btn-ghost-on-dark btn-lg">Talk to us</button>
		</div>
	</div>
</section>
