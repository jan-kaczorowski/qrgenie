<script lang="ts">
	import { ArrowRight, Check, X, Infinity as InfinityIcon, RefreshCw, BarChart3, Edit3, Lock } from '@lucide/svelte';
	import { BRAND } from '$lib/config/brand';
	import { PLANS, LIFETIME_LOCK_PRICE } from '$lib/config/plans';
	import { m } from '$lib/paraglide/messages';

	// Cheapest paid tier, for the "From …" label.
	const fromPrice = PLANS.find((p) => p.id !== 'free')?.price ?? '';
</script>

<svelte:head>
	<title>{m.svd_page_title({ brand: BRAND.name })}</title>
	<meta name="description" content={m.svd_meta_description()} />
</svelte:head>

<section class="section" style="padding-bottom:48px">
	<div class="container">
		<div class="section-head center">
			<span class="eyebrow"><span class="bar"></span> {m.svd_eyebrow()}</span>
			<h1 class="section-head__title" style="font-size:52px">{m.svd_hero_title()}</h1>
			<p class="section-head__sub">
				{m.svd_hero_sub()}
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
						<div style="font-size:18px;font-weight:700;color:var(--ink)">{m.svd_static_title()}</div>
						<div style="font-size:12px;color:var(--fg-3)">{m.svd_static_subtitle()}</div>
					</div>
				</div>
				<p style="font-size:15px;color:var(--fg-2);line-height:1.6;margin-bottom:24px">
					{m.svd_static_desc()}
				</p>
				<div style="display:flex;flex-direction:column;gap:10px">
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_static_pro1()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_static_pro2()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_static_pro3()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> {m.svd_static_con1()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> {m.svd_static_con2()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-3)">
						<X style="width:16px;height:16px;color:var(--danger);flex-shrink:0;margin-top:2px" /> {m.svd_static_con3()}
					</div>
				</div>
				<div style="margin-top:28px;padding-top:20px;border-top:1px solid var(--border-subtle);font-size:13px;color:var(--fg-3)">
					<b style="color:var(--fg-2)">{m.svd_best_for_label()}</b> {m.svd_static_best_for()}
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
							<span style="font-size:18px;font-weight:700;color:var(--ink)">{m.svd_dynamic_title()}</span>
							<span style="font-size:10px;font-weight:700;letter-spacing:0.06em;text-transform:uppercase;color:#fff;background:var(--gradient-brand);padding:3px 9px;border-radius:var(--r-pill)">{m.svd_dynamic_badge()}</span>
						</div>
						<div style="font-size:12px;color:var(--fg-3)">{m.svd_dynamic_subtitle({ price: fromPrice })}</div>
					</div>
				</div>
				<p style="font-size:15px;color:var(--fg-2);line-height:1.6;margin-bottom:24px">
					{m.svd_dynamic_desc()}
				</p>
				<div style="display:flex;flex-direction:column;gap:10px">
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro1()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro2()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro3()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro4()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro5()}
					</div>
					<div style="display:flex;gap:10px;align-items:flex-start;font-size:14px;color:var(--fg-1)">
						<Check style="width:16px;height:16px;color:var(--success);flex-shrink:0;margin-top:2px" /> {m.svd_dynamic_pro6({ price: LIFETIME_LOCK_PRICE })}
					</div>
				</div>
				<div style="margin-top:28px;padding-top:20px;border-top:1px solid var(--border-subtle);font-size:13px;color:var(--fg-3)">
					<b style="color:var(--fg-2)">{m.svd_best_for_label()}</b> {m.svd_dynamic_best_for()}
				</div>
			</div>
		</div>
	</div>
</section>

<!-- Use case examples -->
<section class="section">
	<div class="container">
		<div class="section-head center" style="margin-bottom:40px">
			<span class="eyebrow"><span class="bar"></span> {m.svd_scenarios_eyebrow()}</span>
			<h2 class="section-head__title">{m.svd_scenarios_title()}</h2>
		</div>
		<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:20px">
			{#each [
				{ icon: Edit3, title: m.svd_scenario1_title(), body: m.svd_scenario1_body(), tag: m.svd_scenario1_tag() },
				{ icon: BarChart3, title: m.svd_scenario2_title(), body: m.svd_scenario2_body(), tag: m.svd_scenario2_tag() },
				{ icon: Lock, title: m.svd_scenario3_title(), body: m.svd_scenario3_body(), tag: m.svd_scenario3_tag() }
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
		<h2>{m.svd_cta_title_plain()} <span class="g">{m.svd_cta_title_accent()}</span></h2>
		<p>{m.svd_cta_sub()}</p>
		<div class="final__row">
			<a class="btn btn-gradient btn-lg" href="/qr-code-generator">
				{m.svd_cta_btn_create()} <ArrowRight class="ic" />
			</a>
			<a class="btn btn-ghost-on-dark btn-lg" href="/pricing">{m.svd_cta_btn_pricing()}</a>
		</div>
	</div>
</section>
