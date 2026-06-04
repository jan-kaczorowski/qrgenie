import { sveltekit } from '@sveltejs/kit/vite';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vite';

// During `vite dev` the SPA runs on :5173 and proxies API + runtime routes to
// the Rails backend on :3000 (override with BACKEND_URL).
const backend = process.env.BACKEND_URL || 'http://localhost:3000';

export default defineConfig({
	plugins: [tailwindcss(), sveltekit()],
	server: {
		proxy: {
			'/api': { target: backend, changeOrigin: true },
			'/r': { target: backend, changeOrigin: true },
			'/p': { target: backend, changeOrigin: true },
			'/up': { target: backend, changeOrigin: true }
		}
	},
	test: {
		environment: 'jsdom',
		globals: true,
		setupFiles: ['./src/setupTests.ts']
	}
});
