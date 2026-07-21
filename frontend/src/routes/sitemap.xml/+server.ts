// Per-domain sitemap (prerendered). Lists this build's marketing URLs on its
// own ccTLD, with hreflang alternates to the sister domain for each URL.
import { ALT_DOMAINS, DEFAULT_LOCALE, type Locale } from '$lib/config/locale';

export const prerender = true;

const PATHS = [
	'/',
	'/pricing',
	'/qr-code-generator',
	'/static-vs-dynamic-qr',
	'/what-happens-if-i-cancel',
	'/privacy',
	'/terms',
	'/gdpr',
	...['url', 'pdf', 'menu', 'vcard', 'wifi', 'whatsapp', 'event', 'links', 'payment', 'text'].map(
		(t) => `/qr-code-generator/${t}`
	),
	...['agencies', 'restaurants', 'events', 'invoices'].map((s) => `/use-cases/${s}`)
];

const LOCALES: Locale[] = ['en', 'pl'];
const loc = (l: Locale, p: string) => `https://${ALT_DOMAINS[l]}${p === '/' ? '' : p}`;

export function GET() {
	const urls = PATHS.map((p) => {
		const alts = LOCALES.map(
			(l) => `    <xhtml:link rel="alternate" hreflang="${l}" href="${loc(l, p)}"/>`
		).join('\n');
		return `  <url>\n    <loc>${loc(DEFAULT_LOCALE, p)}</loc>\n${alts}\n  </url>`;
	}).join('\n');

	const xml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">
${urls}
</urlset>
`;
	return new Response(xml, { headers: { 'Content-Type': 'application/xml' } });
}
