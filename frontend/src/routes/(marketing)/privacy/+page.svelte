<script lang="ts">
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	const LAST_UPDATED = 'June 2025';
	const DPO_EMAIL = `privacy@${BRAND.domain}`;
	const CONTACT_EMAIL = `hello@${BRAND.domain}`;
</script>

<svelte:head>
	<title>{m.privacy_meta_title({ brand: BRAND.name })}</title>
	<meta
		name="description"
		content={m.privacy_meta_description({ brand: BRAND.name })}
	/>
</svelte:head>

<!-- Hero -->
<section class="section dark-section" style="padding:80px 0 64px">
	<div class="container" style="position:relative;z-index:1">
		<span class="eyebrow"><span class="bar"></span> {m.privacy_eyebrow()}</span>
		<h1
			style="font-family:var(--font-display);font-weight:400;font-size:52px;line-height:1.04;letter-spacing:-0.025em;color:#fff;margin:16px 0 16px;text-wrap:balance"
		>
			{m.privacy_hero_heading()}
		</h1>
		<p style="font-size:17px;color:rgba(255,255,255,0.62);max-width:52ch;line-height:1.6;margin:0">
			{m.privacy_hero_lead()}
		</p>
		<p style="font-size:13px;color:rgba(255,255,255,0.4);margin:18px 0 0">
			{m.privacy_hero_last_updated({ date: LAST_UPDATED })}
		</p>
	</div>
</section>

<!-- Body -->
<section class="section" style="padding:72px 0 100px">
	<div class="container-narrow prose-wrap">
		<!-- 1. Data we collect -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s1_heading()}</h2>

			<h3 class="prose-h3">{m.privacy_s1_account_h()}</h3>
			<p class="prose-p">
				{m.privacy_s1_account_p({ brand: BRAND.name })}
			</p>

			<h3 class="prose-h3">{m.privacy_s1_billing_h()}</h3>
			<p class="prose-p">
				{m.privacy_s1_billing_stripe()}
				{m.privacy_s1_billing_p({ brand: BRAND.name })}
			</p>

			<h3 class="prose-h3">{m.privacy_s1_qr_h()}</h3>
			<p class="prose-p">
				{m.privacy_s1_qr_p()}
			</p>

			<h3 class="prose-h3">{m.privacy_s1_scan_h()}</h3>
			<p class="prose-p">
				{m.privacy_s1_scan_intro()}
			</p>
			<ul class="prose-list">
				<li>{m.privacy_s1_scan_li_country()}</li>
				<li>{m.privacy_s1_scan_li_device()}</li>
				<li>{m.privacy_s1_scan_li_timestamp()}</li>
				<li>{m.privacy_s1_scan_li_referrer()}</li>
			</ul>
			<p class="prose-p">
				{m.privacy_s1_scan_outro()}
			</p>

			<h3 class="prose-h3">{m.privacy_s1_logs_h()}</h3>
			<p class="prose-p">
				{m.privacy_s1_logs_p()}
			</p>
		</div>

		<!-- 2. How we use it -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s2_heading()}</h2>
			<p class="prose-p">{m.privacy_s2_intro()}</p>
			<ul class="prose-list">
				<li>{m.privacy_s2_li_service()}</li>
				<li>{m.privacy_s2_li_analytics()}</li>
				<li>{m.privacy_s2_li_billing()}</li>
				<li>{m.privacy_s2_li_security()}</li>
				<li>{m.privacy_s2_li_improvement({ brand: BRAND.name })}</li>
			</ul>
		</div>

		<!-- 3. Cookies -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s3_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s3_intro({ brand: BRAND.name })}
			</p>
			<div class="cookie-table">
				<div class="cookie-row cookie-row--head">
					<span>{m.privacy_s3_table_col_name()}</span><span>{m.privacy_s3_table_col_purpose()}</span><span>{m.privacy_s3_table_col_expiry()}</span>
				</div>
				<div class="cookie-row">
					<span><code>qrgenie_jwt</code></span>
					<span>{m.privacy_s3_cookie_jwt_purpose()}</span>
					<span>{m.privacy_s3_cookie_jwt_expiry()}</span>
				</div>
			</div>
			<p class="prose-p" style="margin-top:16px">
				{m.privacy_s3_outro()}
			</p>
		</div>

		<!-- 4. Data retention -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s4_heading()}</h2>
			<ul class="prose-list">
				<li>{m.privacy_s4_li_account()}</li>
				<li>{m.privacy_s4_li_qr()}</li>
				<li>{m.privacy_s4_li_scan()}</li>
				<li>{m.privacy_s4_li_logs()}</li>
				<li>{m.privacy_s4_li_billing()}</li>
			</ul>
		</div>

		<!-- 5. Your rights -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s5_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s5_p_pre()}
				<a href="/gdpr" class="prose-link">{m.privacy_s5_gdpr_link()}</a>
				{m.privacy_s5_p_post()}
			</p>
		</div>

		<!-- 6. Data sharing -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s6_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s6_p_pre()}
				<a href="/gdpr" class="prose-link">{m.privacy_s6_gdpr_link()}</a>
				{m.privacy_s6_p_post()}
			</p>
		</div>

		<!-- 7. Security -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s7_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s7_p()}
			</p>
		</div>

		<!-- 8. Children -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s8_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s8_p({ brand: BRAND.name })}
			</p>
		</div>

		<!-- 9. Changes -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s9_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s9_p({ brand: BRAND.name })}
			</p>
		</div>

		<!-- 10. Contact -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.privacy_s10_heading()}</h2>
			<p class="prose-p">
				{m.privacy_s10_p_intro()}
				<a href="mailto:{DPO_EMAIL}" class="prose-link">{DPO_EMAIL}</a>.
				{m.privacy_s10_p_mid()}
				<a href="mailto:{CONTACT_EMAIL}" class="prose-link">{CONTACT_EMAIL}</a>.
			</p>
		</div>

		<!-- Bottom CTA -->
		<div class="prose-cta">
			<a href="/gdpr" class="btn btn-secondary btn-sm">{m.privacy_cta_gdpr()}</a>
			<a href="/app/settings" class="btn btn-gradient btn-sm">{m.privacy_cta_export()}</a>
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

	.prose-h3 {
		font-size: 17px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
		margin: 24px 0 8px;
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

	/* Cookie table */
	.cookie-table {
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		overflow: hidden;
	}

	.cookie-row {
		display: grid;
		grid-template-columns: 1.4fr 2.5fr 1fr;
		gap: 0;
		padding: 12px 16px;
		border-bottom: 1px solid var(--border-subtle);
		font-size: 13.5px;
		color: var(--fg-2);
		line-height: 1.5;
	}

	.cookie-row:last-child {
		border-bottom: none;
	}

	.cookie-row--head {
		background: var(--bg-sunken);
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.08em;
		text-transform: uppercase;
		color: var(--fg-4);
	}

	.cookie-row code {
		font-family: var(--font-mono);
		font-size: 12px;
		background: var(--bg-muted);
		padding: 1px 5px;
		border-radius: var(--r-xs);
		color: var(--accent);
	}

	.prose-cta {
		display: flex;
		gap: 10px;
		flex-wrap: wrap;
		padding-top: 16px;
		border-top: 1px solid var(--border-subtle);
		margin-top: 32px;
	}

	@media (max-width: 600px) {
		.cookie-row {
			grid-template-columns: 1fr;
			gap: 4px;
		}
	}
</style>
