<script lang="ts">
	// Per-page SEO for the ccTLD-per-language model: self-canonical on this
	// build's domain + cross-domain hreflang alternates (qrgenie.io ↔ skanuj.io)
	// + x-default → English. Rendered once from the marketing layout.
	import { page } from '$app/stores';
	import { ALT_DOMAINS, DEFAULT_LOCALE, type Locale } from '$lib/config/locale';

	const LOCALES: Locale[] = ['en', 'pl'];
	let path = $derived($page.url.pathname === '/' ? '' : $page.url.pathname);
	const href = (loc: Locale) => `https://${ALT_DOMAINS[loc]}${path}`;
</script>

<svelte:head>
	<link rel="canonical" href={href(DEFAULT_LOCALE)} />
	{#each LOCALES as loc}
		<link rel="alternate" hreflang={loc} href={href(loc)} />
	{/each}
	<link rel="alternate" hreflang="x-default" href={href('en')} />
</svelte:head>
