// Finalizes locale resolution for Paraglide. Imported once from the root
// +layout.ts so it runs on both the server (prerender) and the client.
//
// Resolution: on the server/prerender there is no per-request cookie for our
// static marketing build, so use the per-build DEFAULT_LOCALE — which is what
// makes skanuj.io prerender Polish HTML and qrgenie.io English. On the client
// (the SPA app + hydrated marketing) the in-app switcher's cookie wins, else
// DEFAULT_LOCALE. baseLocale stays 'en' so missing translations fall back to
// English at compile time.
import { cookieName, isServer, overwriteGetLocale } from '$lib/paraglide/runtime';
import { AVAILABLE_LOCALES, DEFAULT_LOCALE, isLocale, type Locale } from '$lib/config/locale';

function cookieLocale(): Locale | undefined {
	if (typeof document === 'undefined') return undefined;
	const m = document.cookie.match(new RegExp('(?:^|; )' + cookieName + '=([^;]+)'));
	const v = m ? decodeURIComponent(m[1]) : undefined;
	return isLocale(v) && AVAILABLE_LOCALES.includes(v) ? v : undefined;
}

overwriteGetLocale(() => (isServer ? DEFAULT_LOCALE : (cookieLocale() ?? DEFAULT_LOCALE)));
