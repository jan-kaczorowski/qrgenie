// Finalize Paraglide locale resolution (runs on server/prerender + client).
import '$lib/i18n/setup';

// Single-page app: no server-side rendering, Rails serves the static bundle.
export const ssr = false;
export const prerender = false;
export const trailingSlash = 'never';
