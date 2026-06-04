import adapter from '@sveltejs/adapter-static';
import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';

/** @type {import('@sveltejs/kit').Config} */
const config = {
	preprocess: vitePreprocess(),
	compilerOptions: {
		runes: ({ filename }) => (filename.split(/[/\\]/).includes('node_modules') ? undefined : true)
	},
	kit: {
		// Single-page app: Rails serves the built bundle from public/ with a
		// fallback to index.html, so every client route resolves to the SPA.
		adapter: adapter({
			pages: 'build',
			assets: 'build',
			// SPA fallback for non-prerendered (app) routes. Kept distinct from
			// index.html so the prerendered SEO homepage isn't overwritten.
			fallback: '200.html',
			precompress: false,
			strict: false
		}),
		alias: {
			$components: 'src/lib/components',
			$api: 'src/lib/api',
			$stores: 'src/lib/stores',
			$types: 'src/lib/types',
			$utils: 'src/lib/utils',
			$qr: 'src/lib/qr'
		},
		prerender: {
			// Marketing pages link to live backend routes (QR image endpoints,
			// /r redirects, /p hosted pages). These are served by Rails at runtime,
			// not prerenderable, so don't fail the static build on them.
			handleHttpError: ({ path, message }) => {
				if (path.startsWith('/api') || path.startsWith('/r/') || path.startsWith('/p/')) return;
				throw new Error(message);
			},
			handleUnseenRoutes: 'ignore'
		}
	}
};

export default config;
