<script lang="ts">
	import { page } from '$app/stores';
	import GeneratorWorkspace from '$components/marketing/GeneratorWorkspace.svelte';
	import { QR_TYPES } from '$qr/schema';
	import type { QrType } from '$types';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	const slug = $derived($page.params.type as string);
	const validType = $derived(
		QR_TYPES.find((t) => t.id === slug) ? (slug as QrType) : ('url' as QrType)
	);
	const typeName = $derived(QR_TYPES.find((t) => t.id === slug)?.name ?? 'QR code');
</script>

<svelte:head>
	<title>{m.gen_type_page_title({ type_name: typeName, brand: BRAND.name })}</title>
	<meta name="description" content={m.gen_type_page_description({ type_name: typeName })} />
</svelte:head>

<GeneratorWorkspace initialType={validType} />
