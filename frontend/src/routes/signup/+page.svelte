<script lang="ts">
	import { goto } from '$app/navigation';
	import { authStore } from '$stores/auth.svelte';
	import { ArrowRight, Check } from '@lucide/svelte';
	import Wordmark from '$components/Wordmark.svelte';
	import OauthButtons from '$components/OauthButtons.svelte';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	let name = $state('');
	let email = $state('');
	let password = $state('');
	let error = $state('');
	let loading = $state(false);

	async function handleSubmit(e: Event) {
		e.preventDefault();
		if (!name || !email || !password) {
			error = m.auth_signup_error_fields_required();
			return;
		}
		if (password.length < 8) {
			error = m.auth_signup_error_password_length();
			return;
		}
		error = '';
		loading = true;
		try {
			await authStore.signup(name, email, password);
			goto('/app');
		} catch (err: any) {
			error = err?.message ?? m.auth_signup_error_generic();
		} finally {
			loading = false;
		}
	}
</script>

<svelte:head>
	<title>{m.auth_signup_page_title({ brand: BRAND.name })}</title>
</svelte:head>

<div style="min-height:100vh;display:flex;flex-direction:column;align-items:center;justify-content:center;background:var(--paper);padding:24px">
	<!-- Brand -->
	<a href="/" style="text-decoration:none;display:flex;align-items:center;gap:9px;margin-bottom:32px">
		<img src="/qr-mark.svg" alt={BRAND.name} style="width:32px;height:32px" />
		<Wordmark class="login-wordmark" />
	</a>

	<div style="width:100%;max-width:440px;background:#fff;border:1px solid var(--border-subtle);border-radius:var(--r-2xl);box-shadow:var(--shadow-lg);overflow:hidden">
		<div style="height:3px;background:var(--gradient-brand)"></div>
		<div style="padding:36px 36px 32px">
			<h1 style="font-size:24px;font-weight:600;color:var(--ink);letter-spacing:-0.02em;margin:0 0 6px">{m.auth_signup_heading()}</h1>
			<p style="font-size:14px;color:var(--fg-3);margin:0 0 22px">{m.auth_signup_subtitle()}</p>

			<!-- Badges -->
			<div style="display:flex;flex-wrap:wrap;gap:8px;margin-bottom:24px">
				{#each [m.auth_signup_badge_no_card(), m.auth_signup_badge_static_free(), m.auth_signup_badge_dynamic_free()] as badge}
					<span style="display:inline-flex;align-items:center;gap:6px;font-size:12px;color:var(--fg-2);background:var(--success-subtle);padding:5px 10px;border-radius:var(--r-pill)">
						<Check style="width:13px;height:13px;color:var(--success)" /> {badge}
					</span>
				{/each}
			</div>

			{#if error}
				<div style="background:var(--danger-subtle);border:1px solid rgba(200,50,75,0.2);border-radius:var(--r-md);padding:12px 14px;margin-bottom:20px;font-size:13.5px;color:var(--danger)">
					{error}
				</div>
			{/if}

			<form onsubmit={handleSubmit}>
				<div class="field" style="margin-bottom:14px">
					<label class="field__label" for="signup-name">{m.auth_field_name_label()}</label>
					<input
						id="signup-name"
						class="field__input"
						type="text"
						bind:value={name}
						placeholder={m.auth_field_name_placeholder()}
						autocomplete="name"
						required
						style="width:100%"
					/>
				</div>
				<div class="field" style="margin-bottom:14px">
					<label class="field__label" for="signup-email">{m.auth_field_email_label()}</label>
					<input
						id="signup-email"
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
					<label class="field__label" for="signup-password">{m.auth_field_password_label()}</label>
					<input
						id="signup-password"
						class="field__input"
						type="password"
						bind:value={password}
						placeholder={m.auth_field_password_new_placeholder()}
						autocomplete="new-password"
						minlength="8"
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
						{m.auth_signup_submit_loading()}
					{:else}
						{m.auth_signup_submit()} <ArrowRight class="ic" />
					{/if}
				</button>
			</form>

			<OauthButtons />

			<p style="font-size:11.5px;color:var(--fg-4);text-align:center;margin:16px 0 0;line-height:1.55">
				{m.auth_tos_before()}
				<a href="/terms" style="color:var(--fg-3);text-decoration:underline;text-underline-offset:2px">{m.auth_tos_terms()}</a>
				{m.auth_tos_and()}
				<a href="/privacy" style="color:var(--fg-3);text-decoration:underline;text-underline-offset:2px">{m.auth_tos_privacy()}</a>.
			</p>
		</div>
		<div style="padding:18px 36px;border-top:1px solid var(--border-subtle);background:var(--bg-sunken);text-align:center;font-size:13.5px;color:var(--fg-3)">
			{m.auth_signup_have_account()}
			<a href="/login" style="color:var(--accent);font-weight:600;text-decoration:none">{m.auth_signup_have_account_link()}</a>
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
