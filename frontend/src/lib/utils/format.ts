// Locale-aware number/date/time formatting, keyed off the active UI locale
// (NOT region — currency formatting stays region-driven in region.ts).
// Replaces the hardcoded toLocaleString() / 'en-GB' spots in (app)/app/*.
import { getLocale } from '$lib/paraglide/runtime';

const INTL: Record<string, string> = { en: 'en-GB', pl: 'pl-PL' };
const intlLocale = () => INTL[getLocale()] ?? 'en-GB';

export const formatNumber = (n: number): string =>
	new Intl.NumberFormat(intlLocale()).format(n);

export const formatDate = (d: string | number | Date): string =>
	new Intl.DateTimeFormat(intlLocale(), { day: 'numeric', month: 'short', year: 'numeric' }).format(
		new Date(d)
	);

export const formatTime = (d: string | number | Date): string =>
	new Intl.DateTimeFormat(intlLocale(), { hour: '2-digit', minute: '2-digit' }).format(new Date(d));
