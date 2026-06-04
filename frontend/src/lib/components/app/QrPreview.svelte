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
	let qrInstance: Awaited<ReturnType<typeof createPreview>> = null;

	onMount(async () => {
		qrInstance = await createPreview({ data: data || ' ', style, fg, logo, size });
		if (qrInstance && container) {
			qrInstance.append(container);
		}
	});

	$effect(() => {
		if (qrInstance) {
			qrInstance.update(previewUpdateConfig({ data: data || ' ', style, fg, logo, size }));
		}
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
