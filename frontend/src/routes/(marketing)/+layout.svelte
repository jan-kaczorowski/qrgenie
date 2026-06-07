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
	import { BRAND } from '$lib/config/brand';

	let { children } = $props();

	let navOpen = $state(false);

	// Close the mobile menu whenever the route changes.
	$effect(() => {
		$page.url.pathname;
		navOpen = false;
	});
</script>

<header class="header">
	<div class="container header__inner">
		<a class="brand" href="/" style="text-decoration:none">
			<img src="/qr-mark.svg" alt={BRAND.name} />
			<Wordmark class="brand__name" />
		</a>
		<nav class="nav" class:is-open={navOpen}>
			<a class="nav__item" href="/qr-code-generator" style="text-decoration:none">Generator</a>
			<a class="nav__item" href="/#features" style="text-decoration:none">Features</a>
			<a class="nav__item" href="/use-cases/restaurants" style="text-decoration:none">Solutions</a>
			<a class="nav__item" href="/pricing" style="text-decoration:none">Pricing</a>
			<a class="nav__item" href="/static-vs-dynamic-qr" style="text-decoration:none">Resources</a>
		</nav>
		<div class="header__actions">
			<a class="btn btn-ghost btn-sm" href="/login">Log in</a>
			<a class="btn btn-gradient btn-sm" href="/qr-code-generator">
				Create QR code <ArrowRight class="ic" />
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
					{BRAND.tagline}
				</p>
			</div>
			<div>
				<div class="footer__col-title">Product</div>
				<a class="footer__link" href="/qr-code-generator">Generator</a>
				<a class="footer__link" href="/static-vs-dynamic-qr">Dynamic codes</a>
				<a class="footer__link" href="/#features">Landing pages</a>
				<a class="footer__link" href="/#analytics">Analytics</a>
				<a class="footer__link" href="/pricing">Pricing</a>
			</div>
			<div>
				<div class="footer__col-title">QR types</div>
				<a class="footer__link" href="/qr-code-generator/url">URL</a>
				<a class="footer__link" href="/qr-code-generator/menu">Menu</a>
				<a class="footer__link" href="/qr-code-generator/vcard">vCard</a>
				<a class="footer__link" href="/qr-code-generator/payment">Payment</a>
				<a class="footer__link" href="/qr-code-generator/event">Event</a>
			</div>
			<div>
				<div class="footer__col-title">Company</div>
				<span class="footer__link">About</span>
				<a class="footer__link" href="/what-happens-if-i-cancel">Cancellation policy</a>
				<a class="footer__link" href="/privacy">Privacy</a>
				<a class="footer__link" href="/gdpr">GDPR</a>
				<span class="footer__link">Contact</span>
			</div>
			<div>
				<div class="footer__col-title">Resources</div>
				<a class="footer__link" href="/static-vs-dynamic-qr">Static vs dynamic</a>
				<span class="footer__link">Help center</span>
				<span class="footer__link">Print guide</span>
				<span class="footer__link">Status</span>
			</div>
		</div>
		<div class="footer__bar">
			<span>© 2025 {BRAND.name}. All rights reserved.</span>
			<span>Create once. Change anytime. Never lose control.</span>
		</div>
	</div>
</footer>
