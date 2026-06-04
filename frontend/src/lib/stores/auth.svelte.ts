// Auth store (Svelte 5 runes). Holds the current user + JWT lifecycle.
import { auth, getToken, setToken } from '$api';
import type { User } from '$types';

class AuthStore {
	user = $state<User | null>(null);
	loading = $state(true);

	get isAuthed() {
		return this.user !== null;
	}

	/** Resolve the session from a stored token on app boot. */
	async init() {
		this.loading = true;
		if (!getToken()) {
			this.user = null;
			this.loading = false;
			return;
		}
		try {
			this.user = await auth.me();
		} catch {
			setToken(null);
			this.user = null;
		} finally {
			this.loading = false;
		}
	}

	async login(email: string, password: string) {
		this.user = await auth.login({ email, password });
		return this.user;
	}

	async signup(name: string, email: string, password: string) {
		this.user = await auth.signup({ name, email, password });
		return this.user;
	}

	async logout() {
		await auth.logout();
		this.user = null;
	}
}

export const authStore = new AuthStore();
