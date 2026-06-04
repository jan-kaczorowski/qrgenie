<script lang="ts">
	import { goto } from '$app/navigation';
	import { authStore } from '$stores/auth.svelte';
	import { ArrowRight, Check } from '@lucide/svelte';
	import Wordmark from '$components/Wordmark.svelte';
	import { BRAND } from '$lib/config/brand';

	let name = $state('');
	let email = $state('');
	let password = $state('');
	let error = $state('');
	let loading = $state(false);

	async function handleSubmit(e: Event) {
		e.preventDefault();
		if (!name || !email || !password) {
			error = 'Please fill in all fields.';
			return;
		}
		if (password.length < 8) {
			error = 'Password must be at least 8 characters.';
			return;
		}
		error = '';
		loading = true;
		try {
			await authStore.signup(name, email, password);
			goto('/app');
		} catch (err: any) {
			error = err?.message ?? 'Could not create account. Please try again.';
		} finally {
			loading = false;
		}
	}
</script>

<svelte:head>
	<title>Create account — {BRAND.name}</title>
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
			<h1 style="font-size:24px;font-weight:600;color:var(--ink);letter-spacing:-0.02em;margin:0 0 6px">Create your account</h1>
			<p style="font-size:14px;color:var(--fg-3);margin:0 0 22px">Free forever for static codes. No credit card required.</p>

			<!-- Badges -->
			<div style="display:flex;flex-wrap:wrap;gap:8px;margin-bottom:24px">
				{#each ['No credit card', 'Static codes free forever', '2 dynamic codes free'] as badge}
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
					<label class="field__label" for="signup-name">Your name</label>
					<input
						id="signup-name"
						class="field__input"
						type="text"
						bind:value={name}
						placeholder="Marta Kowalska"
						autocomplete="name"
						required
						style="width:100%"
					/>
				</div>
				<div class="field" style="margin-bottom:14px">
					<label class="field__label" for="signup-email">Email</label>
					<input
						id="signup-email"
						class="field__input"
						type="email"
						bind:value={email}
						placeholder="you@example.com"
						autocomplete="email"
						required
						style="width:100%"
					/>
				</div>
				<div class="field" style="margin-bottom:22px">
					<label class="field__label" for="signup-password">Password</label>
					<input
						id="signup-password"
						class="field__input"
						type="password"
						bind:value={password}
						placeholder="At least 8 characters"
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
						Creating account…
					{:else}
						Create free account <ArrowRight class="ic" />
					{/if}
				</button>
			</form>

			<p style="font-size:11.5px;color:var(--fg-4);text-align:center;margin:16px 0 0;line-height:1.55">
				By signing up you agree to our terms of service and privacy policy.
			</p>
		</div>
		<div style="padding:18px 36px;border-top:1px solid var(--border-subtle);background:var(--bg-sunken);text-align:center;font-size:13.5px;color:var(--fg-3)">
			Already have an account?
			<a href="/login" style="color:var(--accent);font-weight:600;text-decoration:none">Sign in</a>
		</div>
	</div>

	<p style="margin-top:20px;font-size:12px;color:var(--fg-4);text-align:center">
		<a href="/" style="color:var(--fg-4);text-decoration:none">← Back to home</a>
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
