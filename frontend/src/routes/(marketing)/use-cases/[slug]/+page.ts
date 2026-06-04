// Prerender the vertical use-case landing pages (agencies, restaurants, events,
// invoices) for SEO.
export const prerender = true;

export function entries() {
	return ['agencies', 'restaurants', 'events', 'invoices'].map((slug) => ({ slug }));
}
