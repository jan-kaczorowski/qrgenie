// Sets <html lang> on server-rendered/prerendered pages to this build's locale.
// (The client also syncs document.documentElement.lang for the SPA app.)
import type { Handle } from '@sveltejs/kit';
import { DEFAULT_LOCALE } from '$lib/config/locale';
// Runs overwriteGetLocale on the SERVER too, so prerendered messages use this
// build's locale (the root +layout.ts is ssr=false and doesn't load here).
import '$lib/i18n/setup';

export const handle: Handle = ({ event, resolve }) =>
	resolve(event, {
		transformPageChunk: ({ html }) => html.replace('%paraglide.lang%', DEFAULT_LOCALE)
	});
