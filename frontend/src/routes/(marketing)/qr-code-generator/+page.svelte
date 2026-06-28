<script lang="ts">
	import GeneratorWorkspace from '$components/marketing/GeneratorWorkspace.svelte';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';
</script>

<svelte:head>
	<title>{m.gen_page_title({ brand: BRAND.name })}</title>
	<meta name="description" content={m.gen_page_description()} />
</svelte:head>

<GeneratorWorkspace initialType="url" />
