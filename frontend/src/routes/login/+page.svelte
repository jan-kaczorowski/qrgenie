<script lang="ts">
	import { goto } from '$app/navigation';
	import { page } from '$app/state';
	import { authStore } from '$stores/auth.svelte';
	import { ArrowRight } from '@lucide/svelte';
	import Wordmark from '$components/Wordmark.svelte';
	import OauthButtons from '$components/OauthButtons.svelte';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	let email = $state('');
	let password = $state('');
	let loading = $state(false);

	// Surface an error bounced back from the OAuth callback (?oauth_error=…).
	function oauthErrorMessage(code: string): string {
		if (code === 'account_exists') return m.auth_oauth_error_account_exists();
		if (code === 'email_unverified') return m.auth_oauth_error_email_unverified();
		if (code === 'email_missing') return m.auth_oauth_error_email_missing();
		return m.auth_oauth_error_generic();
	}
	let oauthError = $derived(page.url.searchParams.get('oauth_error'));
	let error = $state('');
	let displayError = $derived(error || (oauthError ? oauthErrorMessage(oauthError) : ''));

	async function handleSubmit(e: Event) {
		e.preventDefault();
		if (!email || !password) {
			error = m.auth_login_error_fields_required();
			return;
		}
		error = '';
		loading = true;
		try {
			await authStore.login(email, password);
			goto('/app');
		} catch (err: any) {
			error = err?.message ?? m.auth_login_error_invalid();
		} finally {
			loading = false;
		}
	}
</script>

<svelte:head>
	<title>{m.auth_login_page_title({ brand: BRAND.name })}</title>
</svelte:head>

<div style="min-height:100vh;display:flex;flex-direction:column;align-items:center;justify-content:center;background:var(--paper);padding:24px">
	<!-- Brand -->
	<a href="/" style="text-decoration:none;display:flex;align-items:center;gap:9px;margin-bottom:32px">
		<img src="/qr-mark.svg" alt={BRAND.name} style="width:32px;height:32px" />
		<Wordmark class="login-wordmark" />
	</a>

	<div style="width:100%;max-width:420px;background:#fff;border:1px solid var(--border-subtle);border-radius:var(--r-2xl);box-shadow:var(--shadow-lg);overflow:hidden">
		<div style="height:3px;background:var(--gradient-brand)"></div>
		<div style="padding:36px 36px 32px">
			<h1 style="font-size:24px;font-weight:600;color:var(--ink);letter-spacing:-0.02em;margin:0 0 6px">{m.auth_login_heading()}</h1>
			<p style="font-size:14px;color:var(--fg-3);margin:0 0 28px">{m.auth_login_subtitle()}</p>

			{#if displayError}
				<div style="background:var(--danger-subtle);border:1px solid rgba(200,50,75,0.2);border-radius:var(--r-md);padding:12px 14px;margin-bottom:20px;font-size:13.5px;color:var(--danger)">
					{displayError}
				</div>
			{/if}

			<form onsubmit={handleSubmit}>
				<div class="field" style="margin-bottom:14px">
					<label class="field__label" for="login-email">{m.auth_field_email_label()}</label>
					<input
						id="login-email"
						class="field__input"
						type="email"
						bind:value={email}
						placeholder={m.auth_field_email_placeholder()}
						autocomplete="email"
						required
						style="width:100%"
					/>
				</div>
				<div class="field" style="margin-bottom:22px">
					<label class="field__label" for="login-password">{m.auth_field_password_label()}</label>
					<input
						id="login-password"
						class="field__input"
						type="password"
						bind:value={password}
						placeholder={m.auth_field_password_placeholder()}
						autocomplete="current-password"
						required
						style="width:100%"
					/>
				</div>
				<button
					class="btn btn-gradient btn-lg"
					type="submit"
					disabled={loading}
					style="width:100%;justify-content:center"
				>
					{#if loading}
						{m.auth_login_submit_loading()}
					{:else}
						{m.auth_login_submit()} <ArrowRight class="ic" />
					{/if}
				</button>
			</form>

			<OauthButtons />
		</div>
		<div style="padding:18px 36px;border-top:1px solid var(--border-subtle);background:var(--bg-sunken);text-align:center;font-size:13.5px;color:var(--fg-3)">
			{m.auth_login_no_account()}
			<a href="/signup" style="color:var(--accent);font-weight:600;text-decoration:none">{m.auth_login_no_account_link()}</a>
		</div>
	</div>

	<p style="margin-top:20px;font-size:12px;color:var(--fg-4);text-align:center">
		<a href="/" style="color:var(--fg-4);text-decoration:none">{m.auth_back_to_home()}</a>
	</p>
</div>

<style>
	:global(.login-wordmark) {
		font-size: 20px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.02em;
	}
	:global(.login-wordmark .g) {
		background: var(--gradient-mark);
		-webkit-background-clip: text;
		background-clip: text;
		color: transparent;
	}
</style>
