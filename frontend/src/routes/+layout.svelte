<script lang="ts">
	import '../app.css';
	import { onMount } from 'svelte';
	import { authStore } from '$stores/auth.svelte';
	import { getLocale } from '$lib/paraglide/runtime';

	let { children } = $props();

	onMount(() => {
		authStore.init();
		// Keep <html lang> correct on the client-only SPA surface.
		document.documentElement.lang = getLocale();
	});
</script>

{@render children()}
