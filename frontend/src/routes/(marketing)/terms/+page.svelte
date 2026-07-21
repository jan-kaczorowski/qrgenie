<script lang="ts">
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	const LAST_UPDATED = 'July 2026';
	const CONTACT_EMAIL = `hello@${BRAND.domain}`;
</script>

<svelte:head>
	<title>{m.terms_meta_title({ brand: BRAND.name })}</title>
	<meta name="description" content={m.terms_meta_description({ brand: BRAND.name })} />
</svelte:head>

<!-- Hero -->
<section class="section dark-section" style="padding:80px 0 64px">
	<div class="container" style="position:relative;z-index:1">
		<span class="eyebrow"><span class="bar"></span> {m.terms_eyebrow()}</span>
		<h1
			style="font-family:var(--font-display);font-weight:400;font-size:52px;line-height:1.04;letter-spacing:-0.025em;color:#fff;margin:16px 0 16px;text-wrap:balance"
		>
			{m.terms_hero_heading()}
		</h1>
		<p style="font-size:17px;color:rgba(255,255,255,0.62);max-width:52ch;line-height:1.6;margin:0">
			{m.terms_hero_lead({ brand: BRAND.name })}
		</p>
		<p style="font-size:13px;color:rgba(255,255,255,0.4);margin:18px 0 0">
			{m.terms_hero_last_updated({ date: LAST_UPDATED })}
		</p>
	</div>
</section>

<!-- Body -->
<section class="section" style="padding:72px 0 100px">
	<div class="container-narrow prose-wrap">
		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s1_heading()}</h2>
			<p class="prose-p">{m.terms_s1_p({ brand: BRAND.name })}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s2_heading()}</h2>
			<p class="prose-p">{m.terms_s2_p({ brand: BRAND.name })}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s3_heading()}</h2>
			<p class="prose-p">{m.terms_s3_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s4_heading()}</h2>
			<p class="prose-p">{m.terms_s4_intro({ brand: BRAND.name })}</p>
			<ul class="prose-list">
				<li>{m.terms_s4_li_illegal()}</li>
				<li>{m.terms_s4_li_malware()}</li>
				<li>{m.terms_s4_li_harmful()}</li>
				<li>{m.terms_s4_li_spam()}</li>
				<li>{m.terms_s4_li_abuse()}</li>
			</ul>
			<p class="prose-p">{m.terms_s4_outro()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s5_heading()}</h2>
			<p class="prose-p">{m.terms_s5_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s6_heading()}</h2>
			<p class="prose-p">{m.terms_s6_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s7_heading()}</h2>
			<p class="prose-p">
				{m.terms_s7_p_pre()}
				<a href="/what-happens-if-i-cancel" class="prose-link">{m.terms_s7_cancel_link()}</a>{m.terms_s7_p_post()}
			</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s8_heading()}</h2>
			<p class="prose-p">{m.terms_s8_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s9_heading()}</h2>
			<p class="prose-p">{m.terms_s9_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s10_heading()}</h2>
			<p class="prose-p">{m.terms_s10_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s11_heading()}</h2>
			<p class="prose-p">{m.terms_s11_p({ brand: BRAND.name })}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s12_heading()}</h2>
			<p class="prose-p">{m.terms_s12_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s13_heading()}</h2>
			<p class="prose-p">{m.terms_s13_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s14_heading()}</h2>
			<p class="prose-p">{m.terms_s14_p()}</p>
		</div>

		<div class="prose-section">
			<h2 class="prose-h2">{m.terms_s15_heading()}</h2>
			<p class="prose-p">
				{m.terms_s15_p_intro()}
				<a href="mailto:{CONTACT_EMAIL}" class="prose-link">{CONTACT_EMAIL}</a>.
			</p>
		</div>

		<!-- Bottom CTA -->
		<div class="prose-cta">
			<a href="/privacy" class="btn btn-secondary btn-sm">{m.terms_cta_privacy()}</a>
			<a href="/" class="btn btn-gradient btn-sm">{m.terms_cta_home()}</a>
		</div>
	</div>
</section>

<style>
	.prose-wrap {
		max-width: 740px;
	}
	.prose-section {
		margin-bottom: 52px;
	}
	.prose-h2 {
		font-size: 26px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.02em;
		margin: 0 0 16px;
		padding-bottom: 12px;
		border-bottom: 1px solid var(--border-subtle);
	}
	.prose-p {
		font-size: 15.5px;
		line-height: 1.7;
		color: var(--fg-2);
		margin: 0 0 14px;
		max-width: none;
	}
	.prose-list {
		padding-left: 20px;
		margin: 0 0 14px;
		display: flex;
		flex-direction: column;
		gap: 10px;
	}
	.prose-list li {
		font-size: 15.5px;
		line-height: 1.65;
		color: var(--fg-2);
	}
	.prose-link {
		color: var(--accent);
		text-decoration: underline;
		text-underline-offset: 2px;
	}
	.prose-link:hover {
		color: var(--accent-hover);
	}
	.prose-cta {
		display: flex;
		gap: 10px;
		flex-wrap: wrap;
		padding-top: 16px;
		border-top: 1px solid var(--border-subtle);
		margin-top: 32px;
	}
</style>
