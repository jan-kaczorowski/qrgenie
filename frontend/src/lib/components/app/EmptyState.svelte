<script lang="ts">
	interface Props {
		icon?: import('svelte').Component;
		title: string;
		body?: string;
		cta?: string;
		href?: string;
		onclick?: () => void;
	}

	let { icon: Icon, title, body, cta, href, onclick }: Props = $props();
</script>

<div class="empty">
	{#if Icon}
		<div class="empty__icon">
			<Icon size={28} />
		</div>
	{/if}
	<div class="empty__title">{title}</div>
	{#if body}
		<p class="empty__body">{body}</p>
	{/if}
	{#if cta}
		{#if href}
			<a {href} class="btn btn-gradient btn-sm">{cta}</a>
		{:else if onclick}
			<button class="btn btn-gradient btn-sm" {onclick}>{cta}</button>
		{/if}
	{/if}
</div>

<style>
	.empty {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		padding: 64px 24px;
		text-align: center;
		gap: 12px;
	}
	.empty__icon {
		width: 56px;
		height: 56px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		color: var(--fg-3);
		display: flex;
		align-items: center;
		justify-content: center;
		margin-bottom: 4px;
	}
	.empty__title {
		font-size: 16px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.01em;
	}
	.empty__body {
		font-size: 14px;
		color: var(--fg-3);
		margin: 0;
		max-width: 36ch;
		line-height: 1.5;
	}
</style>
