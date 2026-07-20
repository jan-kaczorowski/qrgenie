<script lang="ts">
	import { oauth, type OauthProvider } from '$api';
	import { m } from '$lib/paraglide/messages';

	// Social login is a full-page navigation (the OmniAuth request phase → provider
	// redirect); a fetch() can't follow the cross-origin hop. Each button just points the
	// browser at the backend authorize URL.
	function go(provider: OauthProvider) {
		window.location.href = oauth.authorizeUrl(provider);
	}

	const providers: { key: OauthProvider; label: () => string }[] = [
		{ key: 'google_oauth2', label: () => m.auth_oauth_google() },
		{ key: 'entra_id', label: () => m.auth_oauth_microsoft() },
		{ key: 'facebook', label: () => m.auth_oauth_facebook() }
	];
</script>

<div class="oauth">
	<div class="oauth__divider"><span>{m.auth_oauth_divider()}</span></div>

	<div class="oauth__buttons">
		{#each providers as p (p.key)}
			<button type="button" class="oauth__btn" onclick={() => go(p.key)}>
				{#if p.key === 'google_oauth2'}
					<svg class="oauth__icon" viewBox="0 0 24 24" aria-hidden="true">
						<path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 0 1-2.2 3.32v2.76h3.56c2.08-1.92 3.28-4.74 3.28-8.09z"/>
						<path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.56-2.76c-.98.66-2.23 1.06-3.72 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84A11 11 0 0 0 12 23z"/>
						<path fill="#FBBC05" d="M5.84 14.09a6.6 6.6 0 0 1 0-4.18V7.07H2.18a11 11 0 0 0 0 9.86l3.66-2.84z"/>
						<path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84C6.71 7.31 9.14 5.38 12 5.38z"/>
					</svg>
				{:else if p.key === 'entra_id'}
					<svg class="oauth__icon" viewBox="0 0 24 24" aria-hidden="true">
						<path fill="#F25022" d="M2 2h9.5v9.5H2z"/>
						<path fill="#7FBA00" d="M12.5 2H22v9.5h-9.5z"/>
						<path fill="#00A4EF" d="M2 12.5h9.5V22H2z"/>
						<path fill="#FFB900" d="M12.5 12.5H22V22h-9.5z"/>
					</svg>
				{:else}
					<svg class="oauth__icon" viewBox="0 0 24 24" aria-hidden="true">
						<path fill="#1877F2" d="M24 12.07C24 5.4 18.63 0 12 0S0 5.4 0 12.07C0 18.1 4.39 23.1 10.13 24v-8.44H7.08v-3.49h3.05V9.41c0-3.02 1.79-4.69 4.53-4.69 1.31 0 2.68.24 2.68.24v2.97h-1.51c-1.49 0-1.96.93-1.96 1.89v2.25h3.33l-.53 3.49h-2.8V24C19.61 23.1 24 18.1 24 12.07z"/>
					</svg>
				{/if}
				<span>{p.label()}</span>
			</button>
		{/each}
	</div>
</div>

<style>
	.oauth {
		margin-top: 20px;
	}
	.oauth__divider {
		display: flex;
		align-items: center;
		text-align: center;
		color: var(--fg-4);
		font-size: 12px;
		margin: 4px 0 16px;
	}
	.oauth__divider::before,
	.oauth__divider::after {
		content: '';
		flex: 1;
		border-bottom: 1px solid var(--border-subtle);
	}
	.oauth__divider span {
		padding: 0 12px;
	}
	.oauth__buttons {
		display: flex;
		flex-direction: column;
		gap: 10px;
	}
	.oauth__btn {
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 10px;
		width: 100%;
		padding: 11px 14px;
		font-size: 14px;
		font-weight: 550;
		color: var(--ink);
		background: #fff;
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-md);
		cursor: pointer;
		transition:
			background 0.15s ease,
			border-color 0.15s ease;
	}
	.oauth__btn:hover {
		background: var(--bg-sunken);
		border-color: var(--border);
	}
	.oauth__icon {
		width: 18px;
		height: 18px;
		flex-shrink: 0;
	}
</style>
