// Thin fetch wrapper around the Rails JSON API.
// Same-origin in production (Rails serves the SPA); proxied to :3000 in dev.

const TOKEN_KEY = 'qrgenie_jwt';

export function getToken(): string | null {
	if (typeof localStorage === 'undefined') return null;
	return localStorage.getItem(TOKEN_KEY);
}

export function setToken(token: string | null) {
	if (typeof localStorage === 'undefined') return;
	if (token) localStorage.setItem(TOKEN_KEY, token);
	else localStorage.removeItem(TOKEN_KEY);
}

export class ApiError extends Error {
	status: number;
	errors: string[];
	constructor(status: number, errors: string[]) {
		super(errors[0] || `Request failed (${status})`);
		this.status = status;
		this.errors = errors;
	}
}

interface RequestOptions {
	method?: string;
	body?: unknown;
	query?: Record<string, string | number | undefined | null>;
	auth?: boolean;
}

function buildUrl(path: string, query?: RequestOptions['query']): string {
	let url = path.startsWith('/') ? path : `/api/v1/${path}`;
	if (query) {
		const qs = Object.entries(query)
			.filter(([, v]) => v !== undefined && v !== null && v !== '')
			.map(([k, v]) => `${encodeURIComponent(k)}=${encodeURIComponent(String(v))}`)
			.join('&');
		if (qs) url += (url.includes('?') ? '&' : '?') + qs;
	}
	return url;
}

export async function request<T>(path: string, opts: RequestOptions = {}): Promise<T> {
	const { method = 'GET', body, query, auth = true } = opts;
	const headers: Record<string, string> = { Accept: 'application/json' };
	if (body !== undefined) headers['Content-Type'] = 'application/json';
	if (auth) {
		const token = getToken();
		if (token) headers['Authorization'] = `Bearer ${token}`;
	}

	const res = await fetch(buildUrl(path, query), {
		method,
		headers,
		body: body !== undefined ? JSON.stringify(body) : undefined
	});

	// Capture a refreshed/issued JWT from auth endpoints.
	const authHeader = res.headers.get('Authorization');
	if (authHeader?.startsWith('Bearer ')) setToken(authHeader.slice(7));

	if (res.status === 204) return undefined as T;

	let payload: unknown = null;
	const text = await res.text();
	if (text) {
		try {
			payload = JSON.parse(text);
		} catch {
			payload = text;
		}
	}

	if (!res.ok) {
		const errs =
			(payload as { errors?: string[] })?.errors ??
			[(payload as { error?: string })?.error ?? `Request failed (${res.status})`];
		throw new ApiError(res.status, errs);
	}

	return ((payload as { data?: T })?.data ?? payload) as T;
}
