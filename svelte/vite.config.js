import devtoolsJson from 'vite-plugin-devtools-json';
import tailwindcss from '@tailwindcss/vite';
import { defineConfig } from 'vitest/config';
import { playwright } from '@vitest/browser-playwright';
import adapter from '@sveltejs/adapter-static';
import { sveltekit } from '@sveltejs/kit/vite';

export default defineConfig({
	plugins: [
		tailwindcss(),
		sveltekit({
			// SvelteKit 3 replaced `$lib` with `#lib` (package.json "imports"); the alias keeps
			// existing `$lib/...` imports working as well. SvelteKit 3.4 deprecates this option
			// and prints a notice at build time: the build still succeeds.
			alias: {
				$lib: 'src/lib'
			},
			// SPA fallback for paths that are not a prerendered file (nginx.conf serves it).
			// Not index.html: that is the prerendered home page, which the fallback would overwrite.
			adapter: adapter({
				fallback: '200.html'
			}),
			// Every page is prerendered (src/routes/+layout.js), but a route with a parameter
			// (e.g. /items/[id]) that no page links to cannot be: leave it to the fallback page
			// and the client-side router instead of failing the build
			prerender: {
				handleUnseenRoutes: 'ignore'
			}
		}),
		devtoolsJson()
	],
	test: {
		expect: { requireAssertions: true },
		projects: [
			{
				test: {
					name: 'client',
					browser: {
						enabled: true,
						provider: playwright(),
						instances: [{ browser: 'chromium', headless: true }]
					},
					include: ['src/**/*.svelte.{test,spec}.{js,ts}'],
					exclude: ['src/lib/server/**']
				}
			},
			{
				test: {
					name: 'server',
					environment: 'node',
					include: ['src/**/*.{test,spec}.{js,ts}'],
					exclude: ['src/**/*.svelte.{test,spec}.{js,ts}']
				}
			}
		]
	}
});
