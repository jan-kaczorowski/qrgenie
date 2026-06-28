import { paraglideVitePlugin } from '@inlang/paraglide-js';
import { sveltekit } from '@sveltejs/kit/vite';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vite';

// During `vite dev` the SPA runs on :5173 and proxies API + runtime routes to
// the Rails backend on :3000 (override with BACKEND_URL).
const backend = process.env.BACKEND_URL || 'http://localhost:3000';

export default defineConfig({
	plugins: [
		// Compiles messages/{locale}.json → src/lib/paraglide (gitignored).
		// Locale resolution is finalized at runtime via overwriteGetLocale in
		// src/lib/i18n/setup.ts (cookie ?? per-build VITE_DEFAULT_LOCALE).
		paraglideVitePlugin({
			project: './project.inlang',
			outdir: './src/lib/paraglide',
			strategy: ['cookie', 'baseLocale']
		}),
		tailwindcss(),
		sveltekit()
	],
	server: {
		// Anchored regex keys so only true backend runtime paths are proxied.
		// A bare '/p' would also swallow SvelteKit routes like /privacy & /pricing,
		// and '/r' would swallow /restaurants etc. — match the slug paths only.
		proxy: {
			'^/api/': { target: backend, changeOrigin: true },
			'^/api$': { target: backend, changeOrigin: true },
			'^/r/': { target: backend, changeOrigin: true },
			'^/p/': { target: backend, changeOrigin: true },
			'^/up$': { target: backend, changeOrigin: true }
		}
	},
	test: {
		environment: 'jsdom',
		globals: true,
		setupFiles: ['./src/setupTests.ts']
	}
});
