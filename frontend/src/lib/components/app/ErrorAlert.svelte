<script lang="ts">
	import { AlertCircle, X } from '@lucide/svelte';

	interface Props {
		message: string;
		onclose?: () => void;
	}

	let { message, onclose }: Props = $props();
</script>

<div class="error-alert" role="alert">
	<AlertCircle size={16} class="ic" />
	<span>{message}</span>
	{#if onclose}
		<button class="error-alert__close" onclick={onclose}>
			<X size={14} />
		</button>
	{/if}
</div>

<style>
	.error-alert {
		display: flex;
		align-items: center;
		gap: 10px;
		padding: 12px 16px;
		background: var(--danger-subtle);
		border: 1px solid rgba(200, 50, 75, 0.2);
		border-radius: var(--r-md);
		font-size: 14px;
		color: var(--danger);
		margin-bottom: 16px;
	}
	.error-alert :global(.ic) {
		flex-shrink: 0;
	}
	.error-alert span {
		flex: 1;
	}
	.error-alert__close {
		background: none;
		border: none;
		cursor: pointer;
		color: var(--danger);
		padding: 2px;
		display: flex;
		border-radius: var(--r-xs);
	}
</style>
