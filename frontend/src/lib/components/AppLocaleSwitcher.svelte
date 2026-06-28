<script lang="ts">
	// In-app language switch for the authed SPA (not SEO-indexed, so no domain
	// change): setLocale writes the Paraglide cookie and reloads so all messages
	// re-render. Only shown when this instance offers more than one locale.
	import { getLocale, setLocale } from '$lib/paraglide/runtime';
	import { AVAILABLE_LOCALES, LOCALE_LABELS, type Locale } from '$lib/config/locale';

	const current = getLocale() as Locale;
	function choose(l: Locale) {
		if (l !== current) setLocale(l);
	}
</script>

{#if AVAILABLE_LOCALES.length > 1}
	<div class="app-locale">
		{#each AVAILABLE_LOCALES as l}
			<button class="app-locale__opt" class:is-active={l === current} onclick={() => choose(l)}>
				{LOCALE_LABELS[l]}
			</button>
		{/each}
	</div>
{/if}

<style>
	.app-locale {
		display: inline-flex;
		gap: 2px;
		background: var(--bg-sunken);
		border-radius: var(--r-pill);
		padding: 2px;
	}
	.app-locale__opt {
		border: none;
		background: transparent;
		color: var(--fg-3);
		font-size: 12px;
		font-weight: 600;
		padding: 4px 10px;
		border-radius: var(--r-pill);
		cursor: pointer;
	}
	.app-locale__opt.is-active {
		background: var(--bg-surface);
		color: var(--ink);
		box-shadow: var(--shadow-xs);
	}
</style>
