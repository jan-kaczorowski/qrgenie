// Prerender one SEO page per supported QR type (the brief's type-specific
// generator pages for organic search coverage).
export const prerender = true;

export function entries() {
	return [
		'url',
		'pdf',
		'menu',
		'vcard',
		'wifi',
		'whatsapp',
		'event',
		'links',
		'payment',
		'text'
	].map((type) => ({ type }));
}
