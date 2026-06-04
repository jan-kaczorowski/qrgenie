<script lang="ts">
	import type { QrMode, QrStatus } from '$types';

	interface Props {
		mode?: QrMode;
		status?: QrStatus;
	}

	let { mode, status }: Props = $props();
</script>

{#if mode === 'dynamic'}
	{#if status === 'paused'}
		<span class="tag tag-paused">Paused</span>
	{:else if status === 'safe_mode'}
		<span class="tag tag-safe">Safe Mode</span>
	{:else}
		<span class="tag-live">Live</span>
	{/if}
{:else}
	<span class="tag-static">Static</span>
{/if}

<style>
	.tag {
		font-size: 10px;
		font-weight: 600;
		letter-spacing: 0.06em;
		text-transform: uppercase;
		padding: 3px 8px;
		border-radius: var(--r-pill);
	}
	.tag-paused {
		color: var(--warning);
		background: var(--warning-subtle);
	}
	.tag-safe {
		color: var(--fg-3);
		background: var(--bg-muted);
	}
</style>
