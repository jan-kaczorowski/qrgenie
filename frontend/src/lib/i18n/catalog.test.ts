import { describe, expect, it } from 'vitest';
import en from '../../../messages/en.json';
import pl from '../../../messages/pl.json';
import * as m from '$lib/paraglide/messages';

// Guards against catalog drift: every English key must have a Polish entry
// (empty string is a valid translation) and reference the same variables.
const E = en as Record<string, unknown>;
const P = pl as Record<string, unknown>;
const keys = (o: Record<string, unknown>) => Object.keys(o).filter((k) => k !== '$schema');

// Collect every interpolated variable for a message value. Handles both the
// plain string form ("hi {name}") and the inlang variant/plural form
// (`[{ declarations, selectors, match: { "countPlural=one": "{count}…" } }]`).
// `input` declarations are the real placeholders; `local` aliases (countPlural,
// countNum…) are derived from an input and must not count as separate vars.
const vars = (v: unknown): string[] => {
	const out = new Set<string>();
	const fromStr = (s: string) => {
		for (const mm of s.matchAll(/\{\s*(\w+)/g)) out.add(mm[1]);
	};
	const walk = (node: unknown) => {
		if (typeof node === 'string') fromStr(node);
		else if (Array.isArray(node)) node.forEach(walk);
		else if (node && typeof node === 'object') {
			const o = node as Record<string, unknown>;
			// declarations like "input count" name the canonical variables
			if (Array.isArray(o.declarations))
				for (const d of o.declarations as string[]) {
					const mm = /^input\s+(\w+)/.exec(d);
					if (mm) out.add(mm[1]);
				}
			if (o.match && typeof o.match === 'object') Object.values(o.match).forEach(walk);
		}
	};
	walk(v);
	// drop local aliases that aren't real inputs (they appear only via match text)
	return [...out].filter((x) => !/^count(Plural|Num|Ordinal)$/.test(x)).sort();
};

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

describe('Polish plural forms (Intl.PluralRules)', () => {
	it('selects one/few/many for scan counts', () => {
		// 1 → one, 2–4 → few, 5+ → many (Polish cardinal categories)
		expect(m.dash_scans({ count: 1 }, { locale: 'pl' })).toBe('1 skan');
		expect(m.dash_scans({ count: 3 }, { locale: 'pl' })).toBe('3 skany');
		expect(m.dash_scans({ count: 5 }, { locale: 'pl' })).toBe('5 skanów');
		expect(m.dash_scans({ count: 22 }, { locale: 'pl' })).toBe('22 skany');
	});

	it('formats analytics tooltip with date + pluralized scans', () => {
		expect(m.analytics_bar_tooltip({ date: '12 Jun', count: 1 }, { locale: 'pl' })).toBe('12 Jun: 1 skan');
		expect(m.analytics_bar_tooltip({ date: '12 Jun', count: 5 }, { locale: 'pl' })).toBe('12 Jun: 5 skanów');
	});

	it('English uses one/other', () => {
		expect(m.dash_scans({ count: 1 }, { locale: 'en' })).toBe('1 scan');
		expect(m.dash_scans({ count: 2 }, { locale: 'en' })).toBe('2 scans');
		expect(m.codedetail_edit_changes({ count: 1 }, { locale: 'en' })).toBe('1 change');
	});
});
