<script lang="ts">
	import { BRAND } from '$lib/config/brand';

	let { variant = 'full', class: className = '' }: { variant?: 'full' | 'plain'; class?: string } = $props();
</script>

{#if variant === 'plain'}
	<span class={className}>{BRAND.name}</span>
{:else}
	<span class={className}>{BRAND.prefix} <span class="g">{BRAND.accent}</span></span>
{/if}
