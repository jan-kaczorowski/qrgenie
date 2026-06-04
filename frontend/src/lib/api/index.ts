// Resource-oriented API surface. See docs/api.md.
import type { Analytics, Campaign, LandingPage, QrCode, User } from '$types';
import { request, setToken } from './client';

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
	me: () => request<User>('me')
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
	update: (id: number, body: Partial<Campaign>) =>
		request<Campaign>(`campaigns/${id}`, { method: 'PATCH', body }),
	destroy: (id: number) => request<void>(`campaigns/${id}`, { method: 'DELETE' })
};

export const landingPages = {
	list: () => request<LandingPage[]>('landing_pages'),
	get: (id: number | string) => request<LandingPage>(`landing_pages/${id}`),
	create: (body: Partial<LandingPage>) =>
		request<LandingPage>('landing_pages', { method: 'POST', body }),
	update: (id: number | string, body: Partial<LandingPage>) =>
		request<LandingPage>(`landing_pages/${id}`, { method: 'PATCH', body }),
	destroy: (id: number | string) => request<void>(`landing_pages/${id}`, { method: 'DELETE' })
};

export const analytics = {
	overview: (range = '14d') => request<Analytics>('analytics', { query: { range } }),
	csvUrl: (range = '14d') => `/api/v1/analytics.csv?range=${range}`
};
