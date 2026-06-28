<script lang="ts">
	import { onMount, onDestroy } from 'svelte';
	import { createPreview, previewUpdateConfig } from '$qr/preview';
	import type { ModuleStyle } from '$types';

	interface Props {
		data: string;
		style?: ModuleStyle;
		fg?: string;
		logo?: boolean;
		size?: number;
		class?: string;
	}

	let {
		data = ' ',
		style = 'square',
		fg = 'gradient',
		logo = false,
		size = 240,
		class: className = ''
	}: Props = $props();

	let container: HTMLDivElement;
	// $state so that assigning it in onMount re-runs the effect below.
	let qrInstance: Awaited<ReturnType<typeof createPreview>> = $state(null);

	onMount(async () => {
		qrInstance = await createPreview({ data: data || ' ', style, fg, logo, size });
		if (qrInstance && container) {
			qrInstance.append(container);
		}
	});

	$effect(() => {
		// Track props with bare references first so they're registered as deps
		// unconditionally (production minification otherwise hoists the reads
		// behind the qrInstance guard) — see the note in marketing/QrBuilder.
		data;
		style;
		fg;
		logo;
		size;
		if (qrInstance) qrInstance.update(previewUpdateConfig({ data: data || ' ', style, fg, logo, size }));
	});

	onDestroy(() => {
		if (container) container.innerHTML = '';
	});
</script>

<div bind:this={container} class="qr-preview-wrap {className}"></div>

<style>
	.qr-preview-wrap {
		display: flex;
		align-items: center;
		justify-content: center;
	}
	.qr-preview-wrap :global(svg),
	.qr-preview-wrap :global(canvas) {
		display: block;
	}
</style>
