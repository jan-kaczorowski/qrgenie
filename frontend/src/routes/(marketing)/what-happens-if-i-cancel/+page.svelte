<script lang="ts">
	import { ArrowRight, Infinity as InfinityIcon, ArrowRightLeft, DownloadCloud, Lock, ShieldCheck, Check } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';
	import { LIFETIME_LOCK_PRICE } from '$lib/config/plans';

	const systemMapSVG = `<svg viewBox="0 0 520 520" width="520" height="520" xmlns="http://www.w3.org/2000/svg">
		<defs><linearGradient id="dec2" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#01B5B1"/><stop offset="1" stop-color="#0066F8"/></linearGradient></defs>
		<g fill="none" stroke="url(#dec2)" stroke-width="1.4">
			<circle cx="120" cy="120" r="8"/><circle cx="380" cy="80" r="8"/><circle cx="260" cy="240" r="8"/><circle cx="120" cy="400" r="8"/><circle cx="420" cy="380" r="8"/>
			<path d="M128 122 L252 238"/><path d="M388 86 L268 238"/><path d="M260 248 L120 392"/><path d="M260 248 L412 374"/><path d="M128 400 L412 380"/>
			<rect x="80" y="80" width="80" height="80" rx="10"/><rect x="340" y="40" width="80" height="80" rx="10"/><rect x="220" y="200" width="80" height="80" rx="10"/><rect x="80" y="360" width="80" height="80" rx="10"/><rect x="380" y="340" width="80" height="80" rx="10"/>
		</g>
	</svg>`;
</script>

<svelte:head>
	<title>What happens if I cancel? — {BRAND.name}</title>
	<meta name="description" content="Honest answer: your QR codes keep working. Static codes never expire. Dynamic codes stay in safe mode, keep redirecting to their last destination." />
</svelte:head>

<!-- Dark hero -->
<section class="section dark-section" style="padding:96px 0 80px">
	<div class="hero__decor" aria-hidden="true" style="opacity:.05;right:-120px;top:40px">{@html systemMapSVG}</div>
	<div class="container" style="position:relative;z-index:1">
		<div class="section-head" style="max-width:720px">
			<span class="eyebrow"><span class="bar"></span> The honest dynamic QR policy</span>
			<h1 style="font-family:var(--font-display);font-weight:400;font-size:62px;line-height:1.02;letter-spacing:-0.025em;color:#fff;margin:0 0 20px;text-wrap:balance">
				What happens to my QR codes if I cancel?
			</h1>
			<p style="font-size:19px;color:rgba(255,255,255,0.65);line-height:1.6;max-width:52ch;margin:0">
				The biggest fear with dynamic QR codes is that they die when a subscription ends. We answer
				it in plain language — on the page, not in the fine print.
			</p>
		</div>
	</div>
</section>

<!-- Three life states -->
<section class="section">
	<div class="container" style="max-width:860px">
		<div style="display:flex;flex-direction:column;gap:20px;margin-bottom:56px">
			<div class="life-state" style="background:#fff;border:1px solid var(--border-subtle);box-shadow:var(--shadow-sm)">
				<div class="life-state__ic ic-green" style="background:rgba(0,210,146,0.10);color:var(--success)">
					<InfinityIcon style="width:18px;height:18px" />
				</div>
				<div>
					<div style="font-size:17px;font-weight:600;color:var(--ink);margin-bottom:6px">Static codes never expire</div>
					<div style="font-size:14.5px;color:var(--fg-2);line-height:1.55">
						A static QR code encodes your content directly into its pattern. It is mathematically
						complete and belongs to you — no server, no subscription, no expiry. It will scan in 50
						years from the same printed paper.
					</div>
				</div>
			</div>
			<div class="life-state" style="background:#fff;border:1px solid var(--border-subtle);box-shadow:var(--shadow-sm)">
				<div class="life-state__ic ic-blue" style="background:rgba(1,134,216,0.10);color:var(--brand-sky)">
					<ArrowRightLeft style="width:18px;height:18px" />
				</div>
				<div>
					<div style="font-size:17px;font-weight:600;color:var(--ink);margin-bottom:6px">Dynamic codes enter safe mode, not the bin</div>
					<div style="font-size:14.5px;color:var(--fg-2);line-height:1.55">
						When you cancel, your dynamic codes are not deleted. They switch to <b>safe mode</b> —
						they keep redirecting to the last destination you set. Editing, analytics, and scheduling
						are paused. You can reactivate any time.
					</div>
				</div>
			</div>
			<div class="life-state" style="background:#fff;border:1px solid var(--border-subtle);box-shadow:var(--shadow-sm)">
				<div class="life-state__ic ic-amber" style="background:rgba(225,168,91,0.10);color:#E1A85B">
					<DownloadCloud style="width:18px;height:18px" />
				</div>
				<div>
					<div style="font-size:17px;font-weight:600;color:var(--ink);margin-bottom:6px">Export everything, any time</div>
					<div style="font-size:14.5px;color:var(--fg-2);line-height:1.55">
						Download your QR code images (PNG, SVG), your destination history, and your scan
						analytics as CSV at any point — before you cancel or after. No data hostage, ever.
					</div>
				</div>
			</div>
		</div>

		<!-- Lock card -->
		<div style="background:var(--bg-inverse);border-radius:var(--r-xl);padding:40px;position:relative;overflow:hidden">
			<div style="position:absolute;inset:0 0 auto 0;height:3px;background:var(--gradient-brand)"></div>
			<div style="display:grid;grid-template-columns:1fr auto;gap:32px;align-items:center">
				<div>
					<div style="width:48px;height:48px;border-radius:var(--r-md);background:var(--gradient-brand);display:flex;align-items:center;justify-content:center;margin-bottom:18px">
						<Lock style="width:24px;height:24px;color:#fff" />
					</div>
					<h3 style="font-size:24px;font-weight:600;color:#fff;letter-spacing:-0.015em;margin-bottom:12px">
						Lifetime redirect lock — {LIFETIME_LOCK_PRICE} once
					</h3>
					<p style="font-size:15px;color:rgba(255,255,255,0.65);line-height:1.55;margin-bottom:20px;max-width:52ch">
						For printed materials that must never go stale — packaging, outdoor signage, high-value
						assets. Pay once per code to guarantee the redirect works forever, independent of your
						subscription. The code is yours.
					</p>
					<div style="display:flex;flex-direction:column;gap:8px">
						{#each ['Redirect guaranteed forever, subscription-independent', 'Full scan history preserved', 'Code image always downloadable', 'Can be re-activated to full dynamic mode at any time'] as feat}
							<div style="display:flex;gap:10px;align-items:flex-start;font-size:13.5px;color:rgba(255,255,255,0.75)">
								<ShieldCheck style="width:15px;height:15px;color:#4ddfa9;flex-shrink:0;margin-top:2px" /> {feat}
							</div>
						{/each}
					</div>
				</div>
				<div style="text-align:center">
					<div style="font-size:40px;font-weight:600;color:#fff;font-family:var(--font-display);letter-spacing:-0.01em;line-height:1">{LIFETIME_LOCK_PRICE}</div>
					<div style="font-size:13px;color:rgba(255,255,255,0.5);margin:4px 0 20px">one-time per code</div>
					<a class="btn btn-on-dark" href="/signup" style="white-space:nowrap">Lock a redirect</a>
				</div>
			</div>
		</div>
	</div>
</section>

<!-- FAQ-style commitments -->
<section class="section-tight" style="border-top:1px solid var(--border-subtle);padding-bottom:80px">
	<div class="container" style="max-width:760px;text-align:center">
		<span class="eyebrow"><span class="bar"></span> Our commitment</span>
		<h2 class="section-head__title" style="margin:16px auto 40px">In plain language</h2>
		<div style="display:grid;grid-template-columns:1fr 1fr;gap:20px;text-align:left">
			{#each [
				{ title: 'We will never delete a code you created', body: 'Your codes — static or dynamic — are not deleted on cancellation. They are archived and stay in your account.' },
				{ title: 'We will never silently break a redirect', body: 'Safe mode means a code keeps pointing to its last destination. No one will scan your code and hit a dead page.' },
				{ title: 'We will always let you export your data', body: 'Your images, destinations, and scan history belong to you. You can export them at any time, for free.' },
				{ title: 'We give you 30 days to reconsider', body: 'If you cancel and then change your mind, reactivating restores all your codes and history instantly.' }
			] as c}
				<div style="background:#fff;border:1px solid var(--border-subtle);border-radius:var(--r-lg);padding:22px;box-shadow:var(--shadow-xs)">
					<div style="font-size:14.5px;font-weight:600;color:var(--ink);margin-bottom:8px">{c.title}</div>
					<p style="font-size:13.5px;color:var(--fg-2);line-height:1.55;margin:0;max-width:none">{c.body}</p>
				</div>
			{/each}
		</div>
	</div>
</section>

<section class="final">
	<div class="container final__inner">
		<h2>QR codes that <span class="g">stay yours.</span></h2>
		<p>No surprise expiry. No locked data. No reprint nightmares. Start free.</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				Create free QR code <ArrowRight class="ic" />
			</a>
			<a class="btn btn-ghost-on-dark btn-lg" href="/pricing">See pricing</a>
		</div>
	</div>
</section>
