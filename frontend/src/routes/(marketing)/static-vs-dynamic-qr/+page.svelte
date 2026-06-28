<script lang="ts">
	import { ArrowRight, Check, X, Infinity as InfinityIcon, RefreshCw, BarChart3, Edit3, Lock } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';

	// Cheapest paid tier, for the "From …" label.
	const fromPrice = PLANS.find((p) => p.id !== 'free')?.price ?? '';
</script>

<svelte:head>
	<title>Static vs Dynamic QR Codes — {BRAND.name}</title>
	<meta name="description" content="Understand the difference between static and dynamic QR codes. Learn when to use each and how dynamic codes let you update destinations after printing." />
</svelte:head>

<section class="section" style="padding-bottom:48px">
	<div class="container">
		<div class="section-head center">
			<span class="eyebrow"><span class="bar"></span> Know the difference</span>
			<h1 class="section-head__title" style="font-size:52px">Static vs dynamic QR codes</h1>
			<p class="section-head__sub">
				One is encoded once and works forever. The other gives you control after the code is already
				printed. Here's how to choose.
			</p>
		</div>
	</div>
</section>

<!-- Comparison table -->
<section class="section-tight" style="padding-bottom:0">
	<div class="container" style="max-width:900px">
		<div style="display:grid;grid-template-columns:1fr 1fr;gap:24px">
			<!-- Static -->
			<div style="background:#fff;border:1px solid var(--border-subtle);border-radius:var(--r-xl);padding:36px;box-shadow:var(--shadow-sm)">
				<div style="display:flex;align-items:center;gap:12px;margin-bottom:20px">
					<div style="width:44px;height:44px;border-radius:var(--r-md);background:var(--bg-muted);display:flex;align-items:center;justify-content:center;color:var(--fg-2)">
						<InfinityIcon style="width:22px;height:22px" />
					</div>
					<div>
						<div style="font-size:18px;font-weight:700;color:var(--ink)">Static QR code</div>
						<div style="font-size:12px;color:var(--fg-3)">Free forever</div>
					</div>
				</div>
				<p style="font-size:15px;color:var(--fg-2);line-height:1.6;margin-bottom:24px">
					Content is encoded directly into the QR matrix. What's printed is what scans. Nothing can
					change it — not even us.
				</p>
				<div style="display:flex;flex-direction:column;gap:10px">
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Never expires — works for the lifetime of the paper
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> No account or subscription needed
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Higher QR density = can encode more data
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> Destination cannot be changed after printing
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> No scan analytics
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> No hosted landing page
					</div>
				</div>
				<div style="margin-top:28px;padding-top:20px;border-top:1px solid var(--border-subtle);font-size:13px;color:var(--fg-3)">
					<b style="color:var(--fg-2)">Best for:</b> Wi-Fi passwords, vCards, one-off events, product packaging with permanent links.
				</div>
			</div>

			<!-- Dynamic -->
			<div style="background:#fff;border:1.5px solid var(--accent);border-radius:var(--r-xl);padding:36px;box-shadow:var(--shadow-brand)">
				<div style="display:flex;align-items:center;gap:12px;margin-bottom:20px">
					<div style="width:44px;height:44px;border-radius:var(--r-md);background:var(--gradient-brand);display:flex;align-items:center;justify-content:center;color:#fff">
						<RefreshCw style="width:22px;height:22px" />
					</div>
					<div>
						<div style="display:flex;align-items:center;gap:8px">
							<span style="font-size:18px;font-weight:700;color:var(--ink)">Dynamic QR code</span>
							<span style="font-size:10px;font-weight:700;letter-spacing:0.06em;text-transform:uppercase;color:#fff;background:var(--gradient-brand);padding:3px 9px;border-radius:var(--r-pill)">Recommended</span>
						</div>
						<div style="font-size:12px;color:var(--fg-3)">From {fromPrice}/mo</div>
					</div>
				</div>
				<p style="font-size:15px;color:var(--fg-2);line-height:1.6;margin-bottom:24px">
					The printed code encodes a short URL you own. Change the destination any time — the
					printed QR never changes.
				</p>
				<div style="display:flex;flex-direction:column;gap:10px">
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Update destination after printing — no reprint
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Real-time scan analytics (country, device, time)
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Hosted landing pages (menu, vCard, payment…)
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Schedule redirects, pause/unpause codes
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Safe mode if you cancel — code keeps working
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> Lifetime redirect lock available ({LIFETIME_LOCK_PRICE} one-time)
					</div>
				</div>
				<div style="margin-top:28px;padding-top:20px;border-top:1px solid var(--border-subtle);font-size:13px;color:var(--fg-3)">
					<b style="color:var(--fg-2)">Best for:</b> Menus, campaigns, posters, packaging, business cards — anything that might change.
				</div>
			</div>
		</div>
	</div>
</section>

<!-- Use case examples -->
<section class="section">
	<div class="container">
		<div class="section-head center" style="margin-bottom:40px">
			<span class="eyebrow"><span class="bar"></span> Real scenarios</span>
			<h2 class="section-head__title">When does it actually matter?</h2>
		</div>
		<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:20px">
			{#each [
				{ icon: Edit3, title: 'Restaurant menu', body: 'Prices change. Dishes rotate. A dynamic code on table cards means you update the menu once in the dashboard — not on every printed card.', tag: 'Use dynamic' },
				{ icon: BarChart3, title: 'Print campaign', body: 'You printed 5,000 flyers pointing to your spring promotion. It ends. A dynamic code redirects to the new offer immediately.', tag: 'Use dynamic' },
				{ icon: Lock, title: 'Wi-Fi access', body: 'The password is what it is. A static code encoded once will still work in 10 years, and never requires a subscription.', tag: 'Use static' }
			] as item}
				<div style="background:#fff;border:1px solid var(--border-subtle);border-radius:var(--r-lg);padding:26px;box-shadow:var(--shadow-sm)">
					<div style="width:40px;height:40px;border-radius:var(--r-md);background:var(--accent-subtle);display:flex;align-items:center;justify-content:center;color:var(--accent);margin-bottom:16px">
						<item.icon style="width:20px;height:20px" />
					</div>
					<div style="font-size:16px;font-weight:600;color:var(--ink);margin-bottom:8px">{item.title}</div>
					<p style="font-size:14px;color:var(--fg-2);line-height:1.55;margin-bottom:16px;max-width:none">{item.body}</p>
					<span style="font-size:11px;font-weight:700;letter-spacing:0.08em;text-transform:uppercase;color:var(--accent);background:var(--accent-subtle);padding:4px 10px;border-radius:var(--r-pill)">{item.tag}</span>
				</div>
			{/each}
		</div>
	</div>
</section>

<!-- CTA -->
<section class="final">
	<div class="container final__inner">
		<h2>Start with a static code. <span class="g">Upgrade when ready.</span></h2>
		<p>Free forever for static codes. No credit card for the first two dynamic codes either.</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				Create free QR code <ArrowRight class="ic" />
			</a>
			<a class="btn btn-ghost-on-dark btn-lg" href="/pricing">See pricing</a>
		</div>
	</div>
</section>
