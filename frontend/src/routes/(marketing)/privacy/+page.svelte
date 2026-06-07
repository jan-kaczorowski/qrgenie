<script lang="ts">
	import { BRAND } from '$lib/config/brand';

	const LAST_UPDATED = 'June 2025';
	const DPO_EMAIL = `privacy@${BRAND.domain}`;
	const CONTACT_EMAIL = `hello@${BRAND.domain}`;
</script>

<svelte:head>
	<title>Privacy Policy — {BRAND.name}</title>
	<meta
		name="description"
		content="How {BRAND.name} collects, uses, and protects your data. We keep it simple, honest, and GDPR-compliant."
	/>
</svelte:head>

<!-- Hero -->
<section class="section dark-section" style="padding:80px 0 64px">
	<div class="container" style="position:relative;z-index:1">
		<span class="eyebrow"><span class="bar"></span> Legal</span>
		<h1
			style="font-family:var(--font-display);font-weight:400;font-size:52px;line-height:1.04;letter-spacing:-0.025em;color:#fff;margin:16px 0 16px;text-wrap:balance"
		>
			Privacy Policy
		</h1>
		<p style="font-size:17px;color:rgba(255,255,255,0.62);max-width:52ch;line-height:1.6;margin:0">
			We respect your privacy and handle your data with care. This policy explains exactly what we
			collect, why, and how long we keep it.
		</p>
		<p style="font-size:13px;color:rgba(255,255,255,0.4);margin:18px 0 0">
			Last updated: {LAST_UPDATED}
		</p>
	</div>
</section>

<!-- Body -->
<section class="section" style="padding:72px 0 100px">
	<div class="container-narrow prose-wrap">
		<!-- 1. Data we collect -->
		<div class="prose-section">
			<h2 class="prose-h2">1. What data we collect</h2>

			<h3 class="prose-h3">Account data</h3>
			<p class="prose-p">
				When you sign up for {BRAND.name}, we collect your <strong>name</strong>,
				<strong>email address</strong>, and a hashed <strong>password</strong>. We use this to
				identify you, send important service emails (receipts, security notices), and enable you to
				log in securely.
			</p>

			<h3 class="prose-h3">Billing data</h3>
			<p class="prose-p">
				If you subscribe to a paid plan, payments are processed by our payment provider (Stripe).
				{BRAND.name} stores only a subscription reference and plan tier — we never see or store your
				full card number, CVC, or bank details.
			</p>

			<h3 class="prose-h3">QR code content &amp; hosted pages</h3>
			<p class="prose-p">
				We store the content you enter when creating QR codes (URLs, vCard details, menus, etc.) and
				any hosted landing pages you publish. This data is yours — you can export or delete it at any
				time from <strong>Settings → Export my data</strong>.
			</p>

			<h3 class="prose-h3">Scan analytics</h3>
			<p class="prose-p">
				When one of your dynamic QR codes is scanned, we log a scan event that includes:
			</p>
			<ul class="prose-list">
				<li>
					<strong>IP-derived country and city</strong> — the IP address itself is not stored; it is
					used only to look up an approximate location and is discarded immediately after.
				</li>
				<li>
					<strong>Device type and operating system</strong> — derived from the User-Agent string
					(e.g. "mobile / iOS 17"). The raw User-Agent string is not stored long-term.
				</li>
				<li>
					<strong>Scan timestamp</strong> — when the scan occurred (UTC).
				</li>
				<li>
					<strong>Referrer</strong> — the HTTP Referer header, if present, to indicate the source of
					the scan.
				</li>
			</ul>
			<p class="prose-p">
				We do <strong>not</strong> track individual users across scans. Each scan is an anonymous
				event.
			</p>

			<h3 class="prose-h3">Usage data &amp; logs</h3>
			<p class="prose-p">
				Our servers generate standard access logs (method, path, status code, response time). These
				are used for debugging and security monitoring and are retained for up to 30 days.
			</p>
		</div>

		<!-- 2. How we use it -->
		<div class="prose-section">
			<h2 class="prose-h2">2. How we use your data</h2>
			<p class="prose-p">We use your data for the following purposes:</p>
			<ul class="prose-list">
				<li>
					<strong>Providing the service</strong> — creating, storing, and redirecting your QR codes;
					serving your hosted landing pages.
				</li>
				<li>
					<strong>Analytics</strong> — aggregating scan events into the dashboard you see under
					<em>Analytics</em>. We never sell this data or share it with advertisers.
				</li>
				<li>
					<strong>Billing &amp; account management</strong> — processing payments, sending invoices,
					and notifying you of plan changes.
				</li>
				<li>
					<strong>Security &amp; abuse prevention</strong> — detecting unusual access patterns,
					preventing spam, and keeping the platform safe.
				</li>
				<li>
					<strong>Product improvement</strong> — understanding how features are used in aggregate, so
					we can improve {BRAND.name}. We use no third-party behavioral tracking (no Hotjar, no
					Mixpanel, no Meta Pixel).
				</li>
			</ul>
		</div>

		<!-- 3. Cookies -->
		<div class="prose-section">
			<h2 class="prose-h2">3. Cookies</h2>
			<p class="prose-p">
				{BRAND.name} uses <strong>only essential cookies</strong> and browser-local storage:
			</p>
			<div class="cookie-table">
				<div class="cookie-row cookie-row--head">
					<span>Name</span><span>Purpose</span><span>Expiry</span>
				</div>
				<div class="cookie-row">
					<span><code>qrgenie_jwt</code></span>
					<span>Stores your authentication token in localStorage so you stay logged in.</span>
					<span>Until logout</span>
				</div>
			</div>
			<p class="prose-p" style="margin-top:16px">
				We do <strong>not</strong> use advertising cookies, analytics cookies, or any third-party
				tracking cookies.
			</p>
		</div>

		<!-- 4. Data retention -->
		<div class="prose-section">
			<h2 class="prose-h2">4. Data retention</h2>
			<ul class="prose-list">
				<li>
					<strong>Account data</strong> is retained as long as your account is active. When you
					delete your account, all personal data is erased within 30 days.
				</li>
				<li>
					<strong>QR code content and landing pages</strong> are retained until you delete them.
					Cancelling a subscription moves dynamic codes to safe mode but does not delete them.
				</li>
				<li>
					<strong>Scan analytics</strong> are retained for 24 months from the date of each scan,
					after which they are permanently deleted.
				</li>
				<li>
					<strong>Server access logs</strong> are retained for 30 days.
				</li>
				<li>
					<strong>Billing records</strong> are retained for 7 years as required by EU accounting
					regulations.
				</li>
			</ul>
		</div>

		<!-- 5. Your rights -->
		<div class="prose-section">
			<h2 class="prose-h2">5. Your rights</h2>
			<p class="prose-p">
				Under GDPR you have the right to access, correct, delete, restrict processing of, and
				receive a portable copy of your personal data. See our <a
					href="/gdpr"
					class="prose-link">GDPR statement</a
				> for the full list and how to exercise each right. You can also download everything in one click
				from <strong>Settings → Export my data</strong>.
			</p>
		</div>

		<!-- 6. Data sharing -->
		<div class="prose-section">
			<h2 class="prose-h2">6. Who we share data with</h2>
			<p class="prose-p">
				We do not sell your data. We share it only with the minimal set of sub-processors required to
				operate the service. See our <a href="/gdpr" class="prose-link">GDPR statement</a> for the
				current sub-processor list.
			</p>
		</div>

		<!-- 7. Security -->
		<div class="prose-section">
			<h2 class="prose-h2">7. Security</h2>
			<p class="prose-p">
				All data is transmitted over HTTPS (TLS 1.2+). Passwords are stored as bcrypt hashes.
				Database backups are encrypted at rest. We apply the principle of least privilege to all
				internal access. No security system is perfect, but we do our best and will notify you
				within 72 hours if a breach affects your personal data.
			</p>
		</div>

		<!-- 8. Children -->
		<div class="prose-section">
			<h2 class="prose-h2">8. Children</h2>
			<p class="prose-p">
				{BRAND.name} is not directed at children under 16. We do not knowingly collect data from
				anyone under that age. If you believe we have done so, please contact us and we will delete
				it promptly.
			</p>
		</div>

		<!-- 9. Changes -->
		<div class="prose-section">
			<h2 class="prose-h2">9. Changes to this policy</h2>
			<p class="prose-p">
				We may update this Privacy Policy from time to time. When we make material changes, we will
				notify you by email and update the "Last updated" date at the top of this page. Continuing
				to use {BRAND.name} after changes take effect means you accept the revised policy.
			</p>
		</div>

		<!-- 10. Contact -->
		<div class="prose-section">
			<h2 class="prose-h2">10. Contact</h2>
			<p class="prose-p">
				For any privacy-related questions or requests, please email us at <a
					href="mailto:{DPO_EMAIL}"
					class="prose-link">{DPO_EMAIL}</a
				>. You can also reach our general support at
				<a href="mailto:{CONTACT_EMAIL}" class="prose-link">{CONTACT_EMAIL}</a>.
			</p>
		</div>

		<!-- Bottom CTA -->
		<div class="prose-cta">
			<a href="/gdpr" class="btn btn-secondary btn-sm">GDPR Statement</a>
			<a href="/app/settings" class="btn btn-gradient btn-sm">Export my data</a>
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
