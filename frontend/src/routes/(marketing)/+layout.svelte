<script lang="ts">
	import { goto } from '$app/navigation';
	import { page } from '$app/stores';
	import {
		ArrowRight,
		Menu,
		X,
		Link,
		Utensils,
		Contact,
		Wifi,
		FileText,
		LayoutList,
		Banknote,
		Type,
		Calendar,
		MessageCircle
	} from '@lucide/svelte';
	import Wordmark from '$components/Wordmark.svelte';
	import SeoHead from '$components/SeoHead.svelte';
	import LocaleSwitcher from '$components/LocaleSwitcher.svelte';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	let { children } = $props();

	let navOpen = $state(false);

	// Close the mobile menu whenever the route changes.
	$effect(() => {
		$page.url.pathname;
		navOpen = false;
	});
</script>

<SeoHead />

<header class="header">
	<div class="container header__inner">
		<a class="brand" href="/" style="text-decoration:none">
			<img src="/qr-mark.svg" alt={BRAND.name} />
			<Wordmark class="brand__name" />
		</a>
		<nav class="nav" class:is-open={navOpen}>
			<a class="nav__item" href="/qr-code-generator" style="text-decoration:none">{m.nav_generator()}</a>
			<a class="nav__item" href="/#features" style="text-decoration:none">{m.nav_features()}</a>
			<a class="nav__item" href="/use-cases/restaurants" style="text-decoration:none">{m.nav_solutions()}</a>
			<a class="nav__item" href="/pricing" style="text-decoration:none">{m.nav_pricing()}</a>
			<a class="nav__item" href="/static-vs-dynamic-qr" style="text-decoration:none">{m.nav_resources()}</a>
		</nav>
		<div class="header__actions">
			<LocaleSwitcher />
			<a class="btn btn-ghost btn-sm" href="/login">{m.common_login()}</a>
			<a class="btn btn-gradient btn-sm" href="/qr-code-generator">
				{m.common_create_qr()} <ArrowRight class="ic" />
			</a>
			<button
				class="nav__toggle"
				aria-label="Toggle menu"
				aria-expanded={navOpen}
				onclick={() => (navOpen = !navOpen)}
			>
				{#if navOpen}<X class="ic" />{:else}<Menu class="ic" />{/if}
			</button>
		</div>
	</div>
</header>

{@render children()}

<footer class="footer">
	<div class="container">
		<div class="footer__grid">
			<div class="footer__brand">
				<div class="footer__brand-row">
					<img src="/qr-mark.svg" alt={BRAND.name} />
					<Wordmark variant="plain" class="footer__brand-name" />
				</div>
				<p class="footer__tagline">
					{m.footer_tagline()}
				</p>
			</div>
			<div>
				<div class="footer__col-title">{m.footer_col_product()}</div>
				<a class="footer__link" href="/qr-code-generator">{m.nav_generator()}</a>
				<a class="footer__link" href="/static-vs-dynamic-qr">{m.footer_dynamic_codes()}</a>
				<a class="footer__link" href="/#features">{m.footer_landing_pages()}</a>
				<a class="footer__link" href="/#analytics">{m.footer_analytics()}</a>
				<a class="footer__link" href="/pricing">{m.nav_pricing()}</a>
			</div>
			<div>
				<div class="footer__col-title">{m.footer_col_qr_types()}</div>
				<a class="footer__link" href="/qr-code-generator/url">{m.footer_type_url()}</a>
				<a class="footer__link" href="/qr-code-generator/menu">{m.footer_type_menu()}</a>
				<a class="footer__link" href="/qr-code-generator/vcard">{m.footer_type_vcard()}</a>
				<a class="footer__link" href="/qr-code-generator/payment">{m.footer_type_payment()}</a>
				<a class="footer__link" href="/qr-code-generator/event">{m.footer_type_event()}</a>
			</div>
			<div>
				<div class="footer__col-title">{m.footer_col_company()}</div>
				<span class="footer__link">{m.footer_about()}</span>
				<a class="footer__link" href="/what-happens-if-i-cancel">{m.footer_cancellation()}</a>
				<a class="footer__link" href="/privacy">{m.footer_privacy()}</a>
				<a class="footer__link" href="/terms">{m.footer_terms()}</a>
				<a class="footer__link" href="/gdpr">{m.footer_gdpr()}</a>
				<span class="footer__link">{m.footer_contact()}</span>
			</div>
			<div>
				<div class="footer__col-title">{m.footer_col_resources()}</div>
				<a class="footer__link" href="/static-vs-dynamic-qr">{m.footer_static_vs_dynamic()}</a>
				<span class="footer__link">{m.footer_help()}</span>
				<span class="footer__link">{m.footer_print_guide()}</span>
				<span class="footer__link">{m.footer_status()}</span>
			</div>
		</div>
		<div class="footer__bar">
			<span>{m.footer_copyright({ brand: BRAND.name })}</span>
			<span>{m.footer_slogan()}</span>
			<span class="footer__credit">
				{m.footer_geoip_credit()}
				<a href="https://db-ip.com" target="_blank" rel="noopener noreferrer">DB-IP</a>
			</span>
		</div>
	</div>
</footer>
