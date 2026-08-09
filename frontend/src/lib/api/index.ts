// Resource-oriented API surface. See docs/api.md.
import type { Analytics, Campaign, Invoice, LandingPage, QrCode, User } from '$types';
import { request, setToken, getToken, ApiError } from './client';

export * from './client';

export const auth = {
	signup: (user: { email: string; password: string; name: string }) =>
		request<User>('signup', { method: 'POST', body: { user }, auth: false }),
	login: (user: { email: string; password: string }) =>
		request<User>('login', { method: 'POST', body: { user }, auth: false }),
	logout: async () => {
		await request<void>('logout', { method: 'DELETE' }).catch(() => undefined);
		setToken(null);
	},
	me: () => request<User>('me'),
	updateMe: (user: Partial<Pick<User, 'name' | 'email' | 'buyer_type' | 'company_name' | 'nip' | 'street' | 'city' | 'zip' | 'countrycode'>>) =>
		request<User>('me', { method: 'PATCH', body: { user } })
};

// Social login (OmniAuth). The provider flow is a full-page navigation to the backend
// (`/api/v1/auth/:provider`), which redirects to /auth/callback?code=… on success.
// `exchange` swaps that one-time code for a JWT — the response's Authorization header is
// captured by the request wrapper (client.ts), so the token is stored just like login.
export type OauthProvider = 'google_oauth2' | 'entra_id' | 'facebook';

export const oauth = {
	authorizeUrl: (provider: OauthProvider) => `/api/v1/auth/${provider}`,
	exchange: (code: string) =>
		request<{ token: string }>('oauth/exchange', { method: 'POST', body: { code }, auth: false })
};

export const invoices = {
	list: () => request<Invoice[]>('invoices'),
	documentUrl: (id: string) => `/api/v1/invoices/${id}/document`
};

export const qrCodes = {
	list: (query?: Record<string, string | number | undefined>) =>
		request<QrCode[]>('qr_codes', { query }),
	get: (id: number | string) => request<QrCode>(`qr_codes/${id}`),
	create: (body: Partial<QrCode>) => request<QrCode>('qr_codes', { method: 'POST', body }),
	update: (id: number | string, body: Partial<QrCode>) =>
		request<QrCode>(`qr_codes/${id}`, { method: 'PATCH', body }),
	destroy: (id: number | string) => request<void>(`qr_codes/${id}`, { method: 'DELETE' }),
	duplicate: (id: number | string) =>
		request<QrCode>(`qr_codes/${id}/duplicate`, { method: 'POST' }),
	pause: (id: number | string) => request<QrCode>(`qr_codes/${id}/pause`, { method: 'POST' }),
	unpause: (id: number | string) => request<QrCode>(`qr_codes/${id}/unpause`, { method: 'POST' }),
	analytics: (id: number | string) => request<Analytics>(`qr_codes/${id}/analytics`)
};

export const campaigns = {
	list: () => request<Campaign[]>('campaigns'),
	create: (body: Partial<Campaign>) => request<Campaign>('campaigns', { method: 'POST', body }),
	update: (id: number | string, body: Partial<Campaign>) =>
		request<Campaign>(`campaigns/${id}`, { method: 'PATCH', body }),
	destroy: (id: number | string) => request<void>(`campaigns/${id}`, { method: 'DELETE' })
};

export const landingPages = {
	list: () => request<LandingPage[]>('landing_pages'),
	get: (id: number | string) => request<LandingPage>(`landing_pages/${id}`),
	create: (body: Partial<LandingPage>) =>
		request<LandingPage>('landing_pages', { method: 'POST', body }),
	update: (id: number | string, body: Partial<LandingPage>) =>
		request<LandingPage>(`landing_pages/${id}`, { method: 'PATCH', body }),
	destroy: (id: number | string) => request<void>(`landing_pages/${id}`, { method: 'DELETE' }),
	uploadFile: async (id: number | string, file: File): Promise<LandingPage> => {
		const fd = new FormData();
		fd.append('file', file);
		const res = await fetch(`/api/v1/landing_pages/${id}/file`, {
			method: 'PUT',
			headers: { Authorization: `Bearer ${getToken()}` },
			body: fd
		});
		if (!res.ok) throw new ApiError(res.status, ['Upload failed']);
		return ((await res.json()) as { data: LandingPage }).data;
	},
	removeFile: async (id: number | string): Promise<LandingPage> => {
		const res = await fetch(`/api/v1/landing_pages/${id}/file`, {
			method: 'DELETE',
			headers: { Authorization: `Bearer ${getToken()}` }
		});
		return ((await res.json()) as { data: LandingPage }).data;
	}
};

export const analytics = {
	overview: (range = '14d') => request<Analytics>('analytics', { query: { range } }),
	csvUrl: (range = '14d') => `/api/v1/analytics.csv?range=${range}`
};

export type BillingInterval = 'month' | 'year';

export interface BillingSubscription {
	status: string;
	current_period_end: string;
	cancel_at_period_end: boolean;
	// A scheduled change to a DIFFERENT paid plan (via a Stripe Subscription
	// Schedule) that takes effect at period end. Null when none is pending.
	pending_plan_key: string | null;
	pending_plan_effective_at: string | null;
	pending_plan_name?: string | null;
	product: {
		name: string;
		plan_key: string;
		interval: BillingInterval;
	};
}

export interface BillingStatus {
	plan: string;
	subscription: BillingSubscription | null;
}

// change_plan is tier-aware on the backend and returns one of:
//   { action: 'checkout' | 'portal', url }  → redirect the browser
//   { action: 'scheduled', subscription }    → downgrade scheduled at period end
export type ChangePlanResult =
	| { action: 'checkout' | 'portal'; url: string }
	| { action: 'scheduled'; subscription: BillingSubscription };

export const billing = {
	checkout: (body: { plan: string; interval: BillingInterval }) =>
		request<{ url: string }>('checkout', { method: 'POST', body }),
	billingStatus: () => request<BillingStatus>('billing'),
	billingPortal: () => request<{ url: string }>('billing_portal', { method: 'POST' }),
	changePlan: (body: { plan: string; interval: BillingInterval }) =>
		request<ChangePlanResult>('billing/change_plan', { method: 'POST', body }),
	cancelDowngrade: () =>
		request<{ subscription: BillingSubscription }>('billing/cancel_downgrade', { method: 'POST' })
};
