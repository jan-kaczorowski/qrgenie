<script lang="ts">
	import { onMount } from 'svelte';
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import { oauth } from '$api';
	import { authStore } from '$stores/auth.svelte';
	import { m } from '$lib/paraglide/messages';

	// Landing point after the OAuth provider round-trip. The backend redirected here with
	// either ?code=… (success — swap it for a JWT) or ?oauth_error=… (bounce to /login).
	onMount(async () => {
		const url = page.url;
		const err = url.searchParams.get('oauth_error');
		if (err) {
			await goto(`/login?oauth_error=${encodeURIComponent(err)}`, { replaceState: true });
			return;
		}

		const code = url.searchParams.get('code');
		if (!code) {
			await goto('/login?oauth_error=oauth_failed', { replaceState: true });
			return;
		}

		try {
			// Stores the JWT (Authorization header captured by the request wrapper), then
			// resolves the current user from it.
			await oauth.exchange(code);
			await authStore.init();
			await goto('/app', { replaceState: true });
		} catch {
			await goto('/login?oauth_error=oauth_failed', { replaceState: true });
		}
	});
</script>

<svelte:head>
	<title>{m.auth_oauth_callback_loading()}</title>
</svelte:head>

<div style="min-height:100vh;display:flex;flex-direction:column;align-items:center;justify-content:center;background:var(--paper);gap:16px">
	<div class="spinner" aria-hidden="true"></div>
	<p style="font-size:14px;color:var(--fg-3)">{m.auth_oauth_callback_loading()}</p>
</div>

<style>
	.spinner {
		width: 32px;
		height: 32px;
		border: 3px solid var(--border-subtle);
		border-top-color: var(--accent);
		border-radius: 50%;
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to {
			transform: rotate(360deg);
		}
	}
</style>
