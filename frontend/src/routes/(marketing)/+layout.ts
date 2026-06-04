// Marketing pages are public and SEO-relevant (the brief's acquisition engine),
// so they are server-rendered and prerendered to static HTML at build time.
// This overrides the SPA-only default in the root +layout.ts.
export const ssr = true;
export const prerender = true;
