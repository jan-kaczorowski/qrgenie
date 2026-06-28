<script lang="ts">
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';
	import { ShieldCheck, Download } from '@lucide/svelte';

	const LAST_UPDATED = 'June 2025';
	const DPO_EMAIL = `privacy@${BRAND.domain}`;
	const CONTROLLER_ADDRESS = `${BRAND.name} Ltd., EU`;
</script>

<svelte:head>
	<title>{m.gdpr_head_title({ brand: BRAND.name })}</title>
	<meta
		name="description"
		content={m.gdpr_head_description({ brand: BRAND.name })}
	/>
</svelte:head>

<!-- Hero -->
<section class="section dark-section" style="padding:80px 0 64px">
	<div class="container" style="position:relative;z-index:1">
		<span class="eyebrow"><span class="bar"></span> {m.gdpr_eyebrow()}</span>
		<h1
			style="font-family:var(--font-display);font-weight:400;font-size:52px;line-height:1.04;letter-spacing:-0.025em;color:#fff;margin:16px 0 16px;text-wrap:balance"
		>
			{m.gdpr_hero_title()}
		</h1>
		<p style="font-size:17px;color:rgba(255,255,255,0.62);max-width:54ch;line-height:1.6;margin:0">
			{m.gdpr_hero_lead({ brand: BRAND.name })}
		</p>
		<p style="font-size:13px;color:rgba(255,255,255,0.4);margin:18px 0 0">
			{m.gdpr_hero_last_updated({ date: LAST_UPDATED })}
		</p>
	</div>
</section>

<!-- Body -->
<section class="section" style="padding:72px 0 100px">
	<div class="container-narrow prose-wrap">
		<!-- Data Controller -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_controller_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_controller_p_before()} <strong>{BRAND.name}</strong>{m.gdpr_controller_p_after()}
			</p>
			<div class="contact-card">
				<ShieldCheck size={20} class="contact-card__ic" />
				<div>
					<div class="contact-card__name">{m.gdpr_controller_card_name({ brand: BRAND.name })}</div>
					<div class="contact-card__detail">{CONTROLLER_ADDRESS}</div>
					<a href="mailto:{DPO_EMAIL}" class="contact-card__email prose-link">{DPO_EMAIL}</a>
				</div>
			</div>
		</div>

		<!-- Lawful Basis -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_lawful_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_lawful_intro()}
			</p>

			<div class="basis-grid">
				<div class="basis-card">
					<div class="basis-card__label">{m.gdpr_lawful_contract_label()}</div>
					<p class="basis-card__text">
						{m.gdpr_lawful_contract_text()}
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">{m.gdpr_lawful_legint_label()}</div>
					<p class="basis-card__text">
						{m.gdpr_lawful_legint_text()}
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">{m.gdpr_lawful_legalob_label()}</div>
					<p class="basis-card__text">
						{m.gdpr_lawful_legalob_text()}
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">{m.gdpr_lawful_consent_label()}</div>
					<p class="basis-card__text">
						{m.gdpr_lawful_consent_text()}
					</p>
				</div>
			</div>
		</div>

		<!-- Data Subject Rights -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_rights_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_rights_intro_before()}
				<a href="mailto:{DPO_EMAIL}" class="prose-link">{DPO_EMAIL}</a>{m.gdpr_rights_intro_after()}
			</p>

			<div class="rights-list">
				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art15_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art15_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art15_body()}
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art16_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art16_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art16_body()}
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art17_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art17_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art17_body_before()}
							<a href="mailto:{DPO_EMAIL}" class="prose-link">{DPO_EMAIL}</a>{m.gdpr_rights_art17_body_after()}
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art18_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art18_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art18_body()}
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art20_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art20_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art20_body()}
						</p>
						<div class="export-prompt">
							<Download size={15} class="export-prompt__ic" />
							<span
								>{m.gdpr_rights_art20_export_prompt()}</span
							>
						</div>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art21_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art21_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art21_body()}
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">{m.gdpr_rights_art77_num()}</div>
					<div>
						<div class="right-item__title">{m.gdpr_rights_art77_title()}</div>
						<p class="right-item__body">
							{m.gdpr_rights_art77_body()}
						</p>
					</div>
				</div>
			</div>
		</div>

		<!-- Data Export -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_export_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_export_intro({ brand: BRAND.name })}
			</p>
			<ul class="prose-list">
				<li>{m.gdpr_export_li_profile()}</li>
				<li>{m.gdpr_export_li_campaigns()}</li>
				<li>{m.gdpr_export_li_pages()}</li>
				<li>{m.gdpr_export_li_qr()}</li>
			</ul>
			<p class="prose-p">
				{m.gdpr_export_outro()}
			</p>
			<div class="export-cta">
				<a href="/app/settings" class="btn btn-gradient btn-sm">
					<Download size={15} />
					{m.gdpr_export_cta_btn()}
				</a>
			</div>
		</div>

		<!-- Sub-processors -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_subprocessors_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_subprocessors_intro()}
			</p>

			<div class="sub-table">
				<div class="sub-row sub-row--head">
					<span>{m.gdpr_subprocessors_col_processor()}</span>
					<span>{m.gdpr_subprocessors_col_purpose()}</span>
					<span>{m.gdpr_subprocessors_col_location()}</span>
					<span>{m.gdpr_subprocessors_col_basis()}</span>
				</div>
				<div class="sub-row">
					<strong>Hetzner / AWS</strong>
					<span>{m.gdpr_subprocessors_hetzner_purpose()}</span>
					<span>{m.gdpr_subprocessors_hetzner_location()}</span>
					<span>{m.gdpr_subprocessors_hetzner_basis()}</span>
				</div>
				<div class="sub-row">
					<strong>Stripe</strong>
					<span>{m.gdpr_subprocessors_stripe_purpose()}</span>
					<span>{m.gdpr_subprocessors_stripe_location()}</span>
					<span>{m.gdpr_subprocessors_stripe_basis()}</span>
				</div>
				<div class="sub-row">
					<strong>Postmark / SendGrid</strong>
					<span>{m.gdpr_subprocessors_postmark_purpose()}</span>
					<span>{m.gdpr_subprocessors_postmark_location()}</span>
					<span>{m.gdpr_subprocessors_postmark_basis()}</span>
				</div>
				<div class="sub-row">
					<strong>Cloudflare</strong>
					<span>{m.gdpr_subprocessors_cloudflare_purpose()}</span>
					<span>{m.gdpr_subprocessors_cloudflare_location()}</span>
					<span>{m.gdpr_subprocessors_cloudflare_basis()}</span>
				</div>
			</div>

			<p class="prose-p" style="margin-top:16px">
				{m.gdpr_subprocessors_outro()}
			</p>
		</div>

		<!-- International Transfers -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_transfers_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_transfers_p()}
			</p>
		</div>

		<!-- Contact / DPO -->
		<div class="prose-section">
			<h2 class="prose-h2">{m.gdpr_contact_h2()}</h2>
			<p class="prose-p">
				{m.gdpr_contact_p1_before()}
				<a href="mailto:{DPO_EMAIL}" class="prose-link">{DPO_EMAIL}</a>{m.gdpr_contact_p1_after()}
			</p>
			<p class="prose-p">
				{m.gdpr_contact_p2_before()}
				<a href="/privacy" class="prose-link">{m.gdpr_nav_privacy()}</a>{m.gdpr_contact_p2_after()}
			</p>
		</div>

		<!-- Bottom nav -->
		<div class="prose-cta">
			<a href="/privacy" class="btn btn-secondary btn-sm">{m.gdpr_nav_privacy()}</a>
			<a href="/app/settings" class="btn btn-gradient btn-sm">
				<Download size={14} />
				{m.gdpr_nav_export()}
			</a>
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

	/* Contact card */
	.contact-card {
		display: flex;
		align-items: flex-start;
		gap: 14px;
		padding: 18px 22px;
		background: var(--bg-sunken);
		border: 1px solid var(--border-default);
		border-radius: var(--r-lg);
		margin-top: 8px;
	}

	:global(.contact-card__ic) {
		color: var(--accent);
		flex-shrink: 0;
		margin-top: 2px;
	}

	.contact-card__name {
		font-size: 14.5px;
		font-weight: 600;
		color: var(--ink);
		margin-bottom: 3px;
	}

	.contact-card__detail {
		font-size: 13px;
		color: var(--fg-3);
		margin-bottom: 5px;
	}

	.contact-card__email {
		font-size: 14px;
	}

	/* Basis grid */
	.basis-grid {
		display: grid;
		grid-template-columns: 1fr 1fr;
		gap: 14px;
		margin-top: 8px;
	}

	.basis-card {
		background: #fff;
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-lg);
		padding: 18px 20px;
		box-shadow: var(--shadow-xs);
	}

	.basis-card__label {
		font-size: 12px;
		font-weight: 700;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--accent);
		margin-bottom: 8px;
	}

	.basis-card__text {
		font-size: 14px;
		line-height: 1.6;
		color: var(--fg-2);
		margin: 0;
		max-width: none;
	}

	/* Rights list */
	.rights-list {
		display: flex;
		flex-direction: column;
		gap: 2px;
		margin-top: 8px;
	}

	.right-item {
		display: grid;
		grid-template-columns: 64px 1fr;
		gap: 16px;
		padding: 18px 0;
		border-bottom: 1px solid var(--border-subtle);
	}

	.right-item:last-child {
		border-bottom: none;
	}

	.right-item__num {
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		color: var(--fg-4);
		font-family: var(--font-mono);
		padding-top: 3px;
	}

	.right-item__title {
		font-size: 16px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
		margin-bottom: 8px;
	}

	.right-item__body {
		font-size: 14.5px;
		line-height: 1.65;
		color: var(--fg-2);
		margin: 0;
		max-width: none;
	}

	/* Export prompt inline */
	.export-prompt {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 10px;
		padding: 10px 14px;
		background: var(--accent-subtle);
		border: 1px solid var(--border-brand);
		border-radius: var(--r-sm);
		font-size: 13.5px;
		color: var(--fg-1);
	}

	:global(.export-prompt__ic) {
		color: var(--accent);
		flex-shrink: 0;
	}

	/* Export CTA */
	.export-cta {
		margin-top: 12px;
	}

	/* Sub-processors table */
	.sub-table {
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		overflow: hidden;
	}

	.sub-row {
		display: grid;
		grid-template-columns: 1.4fr 2.5fr 1fr 0.8fr;
		gap: 0;
		padding: 12px 16px;
		border-bottom: 1px solid var(--border-subtle);
		font-size: 13.5px;
		color: var(--fg-2);
		line-height: 1.5;
		align-items: center;
	}

	.sub-row:last-child {
		border-bottom: none;
	}

	.sub-row--head {
		background: var(--bg-sunken);
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.08em;
		text-transform: uppercase;
		color: var(--fg-4);
	}

	/* Bottom CTA */
	.prose-cta {
		display: flex;
		gap: 10px;
		flex-wrap: wrap;
		padding-top: 16px;
		border-top: 1px solid var(--border-subtle);
		margin-top: 32px;
	}

	@media (max-width: 700px) {
		.basis-grid {
			grid-template-columns: 1fr;
		}

		.right-item {
			grid-template-columns: 1fr;
			gap: 6px;
		}

		.sub-row {
			grid-template-columns: 1fr 1fr;
			gap: 8px;
		}

		.sub-row--head {
			display: none;
		}
	}
</style>
