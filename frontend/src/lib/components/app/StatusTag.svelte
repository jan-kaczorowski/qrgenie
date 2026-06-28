<script lang="ts">
	import { m } from '$lib/paraglide/messages';
	import type { QrMode, QrStatus } from '$types';

	interface Props {
		mode?: QrMode;
		status?: QrStatus;
	}

	let { mode, status }: Props = $props();
</script>

{#if mode === 'dynamic'}
	{#if status === 'paused'}
		<span class="tag tag-paused">{m.appui_status_paused()}</span>
	{:else if status === 'safe_mode'}
		<span class="tag tag-safe">{m.appui_status_safe_mode()}</span>
	{:else}
		<span class="tag-live">{m.appui_status_live()}</span>
	{/if}
{:else}
	<span class="tag-static">{m.appui_status_static()}</span>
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
