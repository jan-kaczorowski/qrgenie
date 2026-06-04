<script lang="ts">
	import { page } from '$app/stores';
	import GeneratorWorkspace from '$components/marketing/GeneratorWorkspace.svelte';
	import { QR_TYPES } from '$qr/schema';
	import type { QrType } from '$types';
	import { BRAND } from '$lib/config/brand';

	const slug = $derived($page.params.type as string);
	const validType = $derived(
		QR_TYPES.find((t) => t.id === slug) ? (slug as QrType) : ('url' as QrType)
	);
	const typeName = $derived(QR_TYPES.find((t) => t.id === slug)?.name ?? 'QR code');
</script>

<svelte:head>
	<title>Create {typeName} QR code — {BRAND.name}</title>
	<meta name="description" content="Create a {typeName} QR code for free. Customize colors, module style, and frame label. Download PNG or SVG instantly." />
</svelte:head>

<GeneratorWorkspace initialType={validType} />
