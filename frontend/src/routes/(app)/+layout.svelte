<script lang="ts">
	import { goto } from '$app/navigation';
	import { page } from '$app/stores';
	import { authStore } from '$stores/auth.svelte';
	import {
		LayoutDashboard,
		Plus,
		QrCode,
		Folder,
		FileText,
		BarChart2,
		Settings,
		CreditCard,
		LogOut,
		Sparkles
	} from '@lucide/svelte';
	import Wordmark from '$components/Wordmark.svelte';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';
	import AppLocaleSwitcher from '$components/AppLocaleSwitcher.svelte';

	let { children } = $props();

	const navItems = [
		{ href: '/app', label: () => m.appnav_nav_dashboard(), icon: LayoutDashboard, exact: true },
		{ href: '/app/create', label: () => m.appnav_nav_create(), icon: Plus },
		{ href: '/app/qr-codes', label: () => m.appnav_nav_qr_codes(), icon: QrCode },
		{ href: '/app/campaigns', label: () => m.appnav_nav_campaigns(), icon: Folder },
		{ href: '/app/landing-pages', label: () => m.appnav_nav_landing_pages(), icon: FileText },
		{ href: '/app/analytics', label: () => m.appnav_nav_analytics(), icon: BarChart2 },
		{ href: '/app/settings', label: () => m.appnav_nav_settings(), icon: Settings },
		{ href: '/app/billing', label: () => m.appnav_nav_billing(), icon: CreditCard }
	];

	function isActive(href: string, exact: boolean | undefined) {
		if (exact) return $page.url.pathname === href;
		return $page.url.pathname.startsWith(href);
	}

	async function handleLogout() {
		await authStore.logout();
		goto('/login');
	}

	$effect(() => {
		if (!authStore.loading && !authStore.isAuthed) {
			goto('/login');
		}
	});

	const pageTitle = $derived(
		navItems.find((n) => isActive(n.href, n.exact))?.label() ?? m.appnav_nav_dashboard()
	);
</script>

<svelte:head>
	<title>{pageTitle} · {BRAND.name}</title>
</svelte:head>

{#if authStore.loading}
	<div class="app-loading">
		<span class="app-loading__spinner"></span>
	</div>
{:else if authStore.isAuthed}
	<div class="app-shell">
		<!-- Sidebar -->
		<aside class="app-sidebar">
			<!-- Brand -->
			<a href="/app" class="app-brand">
				<div class="app-brand__mark">
					<Sparkles size={16} />
				</div>
				<Wordmark class="app-brand__name" />
			</a>

			<div class="app-sidebar__divider"></div>

			<!-- Nav -->
			<nav class="app-nav">
				{#each navItems as item}
					<a
						href={item.href}
						class="app-nav__item"
						class:is-active={isActive(item.href, item.exact)}
					>
						<item.icon size={18} class="ic" />
						<span>{item.label()}</span>
					</a>
				{/each}
			</nav>

			<!-- User area -->
			<div class="app-user">
				<div class="app-user__info">
					<div class="app-user__avatar">
						{authStore.user?.name?.charAt(0).toUpperCase() ?? '?'}
					</div>
					<div class="app-user__meta">
						<div class="app-user__name">{authStore.user?.name}</div>
						<div class="app-user__plan">{m.appnav_user_plan({ plan: authStore.user?.plan ?? '' })}</div>
					</div>
				</div>
				<AppLocaleSwitcher />
				<button class="app-user__logout" onclick={handleLogout} title={m.appnav_logout_title()}>
					<LogOut size={16} />
				</button>
			</div>
		</aside>

		<!-- Main content -->
		<main class="app-main">
			{@render children()}
		</main>
	</div>
{/if}

<style>
	.app-loading {
		display: flex;
		align-items: center;
		justify-content: center;
		min-height: 100vh;
		background: var(--bg-canvas);
	}
	.app-loading__spinner {
		width: 32px;
		height: 32px;
		border-radius: 50%;
		border: 3px solid var(--border-default);
		border-top-color: var(--accent);
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}

	.app-brand {
		display: flex;
		align-items: center;
		gap: 10px;
		text-decoration: none;
		padding: 4px 12px;
		margin-bottom: 4px;
	}
	.app-brand__mark {
		width: 30px;
		height: 30px;
		border-radius: var(--r-md);
		background: var(--gradient-brand);
		display: flex;
		align-items: center;
		justify-content: center;
		color: #fff;
		flex-shrink: 0;
	}
	.app-brand__name {
		font-size: 17px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.02em;
	}
	.app-brand__name .g {
		background: var(--gradient-mark);
		-webkit-background-clip: text;
		background-clip: text;
		color: transparent;
	}

	.app-sidebar__divider {
		height: 1px;
		background: var(--border-subtle);
		margin: 8px 0;
	}

	.app-nav {
		display: flex;
		flex-direction: column;
		gap: 2px;
		flex: 1;
	}

	.app-user {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 8px;
		padding: 10px 12px;
		border-top: 1px solid var(--border-subtle);
		margin-top: 8px;
	}
	.app-user__info {
		display: flex;
		align-items: center;
		gap: 10px;
		min-width: 0;
	}
	.app-user__avatar {
		width: 30px;
		height: 30px;
		border-radius: 50%;
		background: var(--gradient-brand);
		color: #fff;
		font-size: 13px;
		font-weight: 600;
		display: flex;
		align-items: center;
		justify-content: center;
		flex-shrink: 0;
	}
	.app-user__meta {
		min-width: 0;
	}
	.app-user__name {
		font-size: 13px;
		font-weight: 600;
		color: var(--ink);
		white-space: nowrap;
		overflow: hidden;
		text-overflow: ellipsis;
	}
	.app-user__plan {
		font-size: 11px;
		color: var(--fg-3);
		text-transform: capitalize;
	}
	.app-user__logout {
		background: none;
		border: none;
		cursor: pointer;
		color: var(--fg-3);
		padding: 6px;
		border-radius: var(--r-sm);
		display: flex;
		align-items: center;
		transition: color 140ms, background 140ms;
		flex-shrink: 0;
	}
	.app-user__logout:hover {
		color: var(--danger);
		background: var(--danger-subtle);
	}
</style>
