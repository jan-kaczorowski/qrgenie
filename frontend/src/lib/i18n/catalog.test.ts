import { describe, expect, it } from 'vitest';
import en from '../../../messages/en.json';
import pl from '../../../messages/pl.json';

// Guards against catalog drift: every English key must have a Polish entry
// (empty string is a valid translation) and reference the same variables.
const E = en as Record<string, unknown>;
const P = pl as Record<string, unknown>;
const keys = (o: Record<string, unknown>) => Object.keys(o).filter((k) => k !== '$schema');
// Variable names referenced, incl. inside ICU like {count, plural, …} / {count, number}.
const vars = (s: unknown) =>
	typeof s === 'string' ? [...new Set([...s.matchAll(/\{\s*(\w+)/g)].map((m) => m[1]))].sort() : [];

describe('message catalogs (en ↔ pl)', () => {
	it('have identical key sets', () => {
		const ek = keys(E).sort();
		const pk = keys(P).sort();
		expect(ek.filter((k) => !(k in P))).toEqual([]); // none missing in pl
		expect(pk.filter((k) => !(k in E))).toEqual([]); // none extra in pl
		expect(ek).toEqual(pk);
	});

	it('reference the same variables per key', () => {
		const mismatched = keys(E).filter((k) => JSON.stringify(vars(E[k])) !== JSON.stringify(vars(P[k])));
		expect(mismatched).toEqual([]);
	});
});
