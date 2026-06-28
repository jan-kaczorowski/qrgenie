<script lang="ts">
	// Marketing language switch — ccTLD model, so each language lives on its own
	// domain; switching links to the sister domain at the same path (preserving
	// SEO). The authed app uses a cookie-based switch instead (Phase 2).
	import { page } from '$app/stores';
	import { getLocale } from '$lib/paraglide/runtime';
	import { ALT_DOMAINS, LOCALE_LABELS, type Locale } from '$lib/config/locale';

	const LOCALES: Locale[] = ['en', 'pl'];
	const current = getLocale() as Locale;
	let path = $derived($page.url.pathname === '/' ? '' : $page.url.pathname);
	const others = LOCALES.filter((l) => l !== current);
</script>

<div class="locale-switch" aria-label="Language">
	<span class="locale-switch__cur">{LOCALE_LABELS[current]}</span>
	{#each others as loc}
		<a class="locale-switch__alt" href={`https://${ALT_DOMAINS[loc]}${path}`} hreflang={loc} rel="alternate">
			{LOCALE_LABELS[loc]}
		</a>
	{/each}
</div>

<style>
	.locale-switch {
		display: inline-flex;
		align-items: center;
		gap: 8px;
		font-size: 13px;
		font-weight: 500;
	}
	.locale-switch__cur {
		color: var(--fg-3);
	}
	.locale-switch__alt {
		color: var(--accent);
		text-decoration: none;
	}
	.locale-switch__alt:hover {
		text-decoration: underline;
	}
</style>
