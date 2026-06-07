<script lang="ts">
	import { BRAND } from '$lib/config/brand';
	import { ShieldCheck, Download } from '@lucide/svelte';

	const LAST_UPDATED = 'June 2025';
	const DPO_EMAIL = `privacy@${BRAND.domain}`;
	const CONTROLLER_ADDRESS = `${BRAND.name} Ltd., EU`;
</script>

<svelte:head>
	<title>GDPR Statement — {BRAND.name}</title>
	<meta
		name="description"
		content="{BRAND.name}'s GDPR statement: lawful basis, your rights, data controller, sub-processors, and how to export or delete your data."
	/>
</svelte:head>

<!-- Hero -->
<section class="section dark-section" style="padding:80px 0 64px">
	<div class="container" style="position:relative;z-index:1">
		<span class="eyebrow"><span class="bar"></span> Legal</span>
		<h1
			style="font-family:var(--font-display);font-weight:400;font-size:52px;line-height:1.04;letter-spacing:-0.025em;color:#fff;margin:16px 0 16px;text-wrap:balance"
		>
			GDPR Statement
		</h1>
		<p style="font-size:17px;color:rgba(255,255,255,0.62);max-width:54ch;line-height:1.6;margin:0">
			{BRAND.name} is committed to the EU General Data Protection Regulation. This page explains our
			lawful basis for processing, your rights, and how to exercise them.
		</p>
		<p style="font-size:13px;color:rgba(255,255,255,0.4);margin:18px 0 0">
			Last updated: {LAST_UPDATED}
		</p>
	</div>
</section>

<!-- Body -->
<section class="section" style="padding:72px 0 100px">
	<div class="container-narrow prose-wrap">
		<!-- Data Controller -->
		<div class="prose-section">
			<h2 class="prose-h2">Data Controller</h2>
			<p class="prose-p">
				The data controller responsible for your personal data is <strong>{BRAND.name}</strong>. If
				you have questions about how we handle your data or wish to exercise a data subject right,
				contact our Data Protection Officer at:
			</p>
			<div class="contact-card">
				<ShieldCheck size={20} class="contact-card__ic" />
				<div>
					<div class="contact-card__name">{BRAND.name} — Data Protection Officer</div>
					<div class="contact-card__detail">{CONTROLLER_ADDRESS}</div>
					<a href="mailto:{DPO_EMAIL}" class="contact-card__email prose-link">{DPO_EMAIL}</a>
				</div>
			</div>
		</div>

		<!-- Lawful Basis -->
		<div class="prose-section">
			<h2 class="prose-h2">Lawful Basis for Processing</h2>
			<p class="prose-p">
				Under Article 6 GDPR we rely on the following legal bases to process personal data:
			</p>

			<div class="basis-grid">
				<div class="basis-card">
					<div class="basis-card__label">Contract performance</div>
					<p class="basis-card__text">
						Processing your account details, QR code content, and hosted pages is necessary to
						deliver the service you have contracted for (Article 6(1)(b)).
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">Legitimate interests</div>
					<p class="basis-card__text">
						Aggregating anonymised scan analytics to improve the platform and prevent abuse
						(Article 6(1)(f)). We have assessed that these interests do not override your rights.
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">Legal obligation</div>
					<p class="basis-card__text">
						Retaining billing records as required by EU accounting regulations (Article 6(1)(c)).
					</p>
				</div>
				<div class="basis-card">
					<div class="basis-card__label">Consent</div>
					<p class="basis-card__text">
						We do not rely on consent as a primary basis for processing. If we ever introduce
						optional communications or cookies beyond essential ones, we will ask for explicit,
						granular consent.
					</p>
				</div>
			</div>
		</div>

		<!-- Data Subject Rights -->
		<div class="prose-section">
			<h2 class="prose-h2">Your Data Subject Rights</h2>
			<p class="prose-p">
				As a data subject under GDPR you have the following rights. You can exercise most of them
				directly in the app; for anything else, email <a
					href="mailto:{DPO_EMAIL}"
					class="prose-link">{DPO_EMAIL}</a
				>.
			</p>

			<div class="rights-list">
				<div class="right-item">
					<div class="right-item__num">Art. 15</div>
					<div>
						<div class="right-item__title">Right of Access</div>
						<p class="right-item__body">
							You can request a copy of all personal data we hold about you. Use the
							<strong>Export my data</strong> button in Settings for a full machine-readable JSON
							export, or email us for a human-readable summary.
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 16</div>
					<div>
						<div class="right-item__title">Right to Rectification</div>
						<p class="right-item__body">
							Update your name or email at any time in <strong>Settings → Profile</strong>. If any
							other data is inaccurate, contact us and we'll correct it within 30 days.
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 17</div>
					<div>
						<div class="right-item__title">Right to Erasure ("Right to be Forgotten")</div>
						<p class="right-item__body">
							You may delete individual QR codes and landing pages from the dashboard at any time.
							To delete your entire account and all associated personal data, email us at <a
								href="mailto:{DPO_EMAIL}"
								class="prose-link">{DPO_EMAIL}</a
							>. Erasure is completed within 30 days, except for billing records we must retain by
							law.
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 18</div>
					<div>
						<div class="right-item__title">Right to Restriction of Processing</div>
						<p class="right-item__body">
							If you contest the accuracy of your data, or object to our processing, you can ask us
							to restrict processing while we resolve the dispute. Email us to invoke this right.
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 20</div>
					<div>
						<div class="right-item__title">Right to Data Portability</div>
						<p class="right-item__body">
							You have the right to receive your data in a structured, commonly used,
							machine-readable format (JSON). Use <strong>Settings → Export my data</strong> to
							download a complete export of your account, campaigns, landing pages, QR codes, and
							scan history.
						</p>
						<div class="export-prompt">
							<Download size={15} class="export-prompt__ic" />
							<span
								>Go to <a href="/app/settings" class="prose-link">Settings → Export my data</a> to
								download your JSON export.</span
							>
						</div>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 21</div>
					<div>
						<div class="right-item__title">Right to Object</div>
						<p class="right-item__body">
							You may object to processing based on our legitimate interests (e.g. aggregate
							analytics). Email us stating your grounds and we will review whether compelling
							legitimate grounds to continue exist.
						</p>
					</div>
				</div>

				<div class="right-item">
					<div class="right-item__num">Art. 77</div>
					<div>
						<div class="right-item__title">Right to Lodge a Complaint</div>
						<p class="right-item__body">
							You have the right to lodge a complaint with the supervisory authority in your EU
							member state. In Ireland this is the Data Protection Commission (dataprotection.ie);
							in Poland, UODO (uodo.gov.pl).
						</p>
					</div>
				</div>
			</div>
		</div>

		<!-- Data Export -->
		<div class="prose-section">
			<h2 class="prose-h2">Data Export — "Export my data"</h2>
			<p class="prose-p">
				{BRAND.name} provides a one-click GDPR data export from <strong
					>Settings → Export my data</strong
				>. The export is a JSON file containing:
			</p>
			<ul class="prose-list">
				<li>Your account profile (name, email, plan, account creation date)</li>
				<li>All your campaigns with names, colours, and codes counts</li>
				<li>All your landing pages including their content data</li>
				<li>
					All your QR codes including content, design settings, destination history, and scan counts
				</li>
			</ul>
			<p class="prose-p">
				This export is available to all users at no additional cost. It is machine-readable (JSON)
				and human-readable. You can use it to migrate to another platform or simply to keep a local
				backup of your data.
			</p>
			<div class="export-cta">
				<a href="/app/settings" class="btn btn-gradient btn-sm">
					<Download size={15} />
					Export my data
				</a>
			</div>
		</div>

		<!-- Sub-processors -->
		<div class="prose-section">
			<h2 class="prose-h2">Sub-processors</h2>
			<p class="prose-p">
				We use the following third-party sub-processors. Each is bound by a Data Processing
				Agreement and by EU adequacy decisions or Standard Contractual Clauses where applicable.
			</p>

			<div class="sub-table">
				<div class="sub-row sub-row--head">
					<span>Processor</span>
					<span>Purpose</span>
					<span>Location</span>
					<span>Basis</span>
				</div>
				<div class="sub-row">
					<strong>Hetzner / AWS</strong>
					<span>Application hosting &amp; file storage (Active Storage)</span>
					<span>EU (Germany / Ireland)</span>
					<span>Adequacy</span>
				</div>
				<div class="sub-row">
					<strong>Stripe</strong>
					<span>Payment processing</span>
					<span>US / EU</span>
					<span>SCC</span>
				</div>
				<div class="sub-row">
					<strong>Postmark / SendGrid</strong>
					<span>Transactional email (receipts, account notifications)</span>
					<span>US</span>
					<span>SCC</span>
				</div>
				<div class="sub-row">
					<strong>Cloudflare</strong>
					<span>DNS, DDoS protection, CDN edge caching</span>
					<span>EU / US</span>
					<span>SCC</span>
				</div>
			</div>

			<p class="prose-p" style="margin-top:16px">
				We will update this list when we add or remove sub-processors and notify existing users by
				email with 30 days notice for material additions.
			</p>
		</div>

		<!-- International Transfers -->
		<div class="prose-section">
			<h2 class="prose-h2">International Data Transfers</h2>
			<p class="prose-p">
				Our primary infrastructure is located within the European Economic Area. Where sub-processors
				are based in third countries (e.g. the United States), transfers are covered by Standard
				Contractual Clauses (SCCs) approved by the European Commission under GDPR Article 46(2)(c),
				or by an applicable adequacy decision. No personal data is transferred to countries without
				an appropriate safeguard.
			</p>
		</div>

		<!-- Contact / DPO -->
		<div class="prose-section">
			<h2 class="prose-h2">Contact &amp; DPO</h2>
			<p class="prose-p">
				For all GDPR-related matters, including data subject rights requests, please contact our
				Data Protection Officer at <a href="mailto:{DPO_EMAIL}" class="prose-link">{DPO_EMAIL}</a>.
				We aim to respond within 5 business days and will always meet the 30-day statutory deadline.
			</p>
			<p class="prose-p">
				For a broader overview of our data practices, see our <a
					href="/privacy"
					class="prose-link">Privacy Policy</a
				>.
			</p>
		</div>

		<!-- Bottom nav -->
		<div class="prose-cta">
			<a href="/privacy" class="btn btn-secondary btn-sm">Privacy Policy</a>
			<a href="/app/settings" class="btn btn-gradient btn-sm">
				<Download size={14} />
				Export my data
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
