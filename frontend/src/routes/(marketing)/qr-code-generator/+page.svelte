<script lang="ts">
	import GeneratorWorkspace from '$components/marketing/GeneratorWorkspace.svelte';
	import { BRAND } from '$lib/config/brand';
</script>

<svelte:head>
	<title>Create a QR code — {BRAND.name}</title>
	<meta name="description" content="Create beautiful, customizable QR codes for free. Static or dynamic, PNG or SVG, with frame labels, logo, and color options." />
</svelte:head>

<GeneratorWorkspace initialType="url" />
