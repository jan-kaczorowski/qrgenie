// UI-language axis — SEPARATE from region.ts (which is payment/currency only).
// This instance's default language + the set it offers are build-time env:
//   VITE_DEFAULT_LOCALE   (e.g. 'en' on qrgenie.io, 'pl' on skanuj.io)
//   VITE_AVAILABLE_LOCALES (comma list, e.g. 'en,pl')
// Keep in sync with project.inlang/settings.json `locales` and the backend
// DEFAULT_LOCALE/AVAILABLE_LOCALES env.

export type Locale = 'en' | 'pl';

export const isLocale = (v: unknown): v is Locale => v === 'en' || v === 'pl';

const env = import.meta.env as Record<string, string | undefined>;

export const DEFAULT_LOCALE: Locale = isLocale(env?.VITE_DEFAULT_LOCALE)
	? (env.VITE_DEFAULT_LOCALE as Locale)
	: 'en';

export const AVAILABLE_LOCALES: Locale[] = (() => {
	const raw = env?.VITE_AVAILABLE_LOCALES?.split(',').map((s) => s.trim());
	const list = raw?.filter(isLocale) as Locale[] | undefined;
	return list && list.length ? list : ['en', 'pl'];
})();

export const LOCALE_LABELS: Record<Locale, string> = { en: 'English', pl: 'Polski' };

// Default payment currency per UI locale. Used as the starting currency for new
// payment QR codes / landing pages (still overridable per page). Polish → PLN;
// English → EUR (the only other currency the payment encoders support).
export const LOCALE_CURRENCY: Record<Locale, string> = { en: 'EUR', pl: 'PLN' };

export function currencyForLocale(locale: Locale): string {
	return LOCALE_CURRENCY[locale] ?? 'EUR';
}

// ccTLD per language — used for cross-domain hreflang + the marketing switcher.
export const ALT_DOMAINS: Record<Locale, string> = { en: 'qrgenie.io', pl: 'skanuj.io' };
