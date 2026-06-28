// One-off: convert count-bearing messages to proper Paraglide plural variants
// (inlang message-format@4 array form). English: one/other. Polish: one/few/many/other.
// Patches the canonical catalogs AND their source fragments so a future
// `merge-messages` re-run keeps the variants. Run: bun scripts/apply-plurals.mjs
import { readFileSync, writeFileSync } from 'node:fs';

// declarations/selectors shared by every plural message
const decl = (extra = []) => ['input count', 'local countPlural = count: plural', ...extra];

// Build a variant message: matchMap is { one: 'text', few: ..., many, other }
const variant = (matchMap, declarations = decl()) => [
	{
		declarations,
		selectors: ['countPlural'],
		match: Object.fromEntries(Object.entries(matchMap).map(([cat, txt]) => [`countPlural=${cat}`, txt]))
	}
];

// EN needs only one/other; PL needs one/few/many/other.
const PATCH = {
	dash_scans: {
		en: variant({ one: '{count} scan', other: '{count} scans' }),
		pl: variant({ one: '{count} skan', few: '{count} skany', many: '{count} skanów', other: '{count} skanu' })
	},
	codes_page_sub: {
		en: variant({ one: '{count} code total', other: '{count} codes total' }),
		pl: variant({
			one: '{count} kod łącznie',
			few: '{count} kody łącznie',
			many: '{count} kodów łącznie',
			other: '{count} kodu łącznie'
		})
	},
	camp_stat_codes: {
		en: variant({ one: '{count} code', other: '{count} codes' }),
		pl: variant({ one: '{count} kod', few: '{count} kody', many: '{count} kodów', other: '{count} kodu' })
	},
	camp_stat_scans: {
		// preserve thousands formatting via a number local (campaign totals can be large)
		en: variant({ one: '{countNum} scan', other: '{countNum} scans' }, decl(['local countNum = count: number'])),
		pl: variant(
			{ one: '{countNum} skan', few: '{countNum} skany', many: '{countNum} skanów', other: '{countNum} skanu' },
			decl(['local countNum = count: number'])
		)
	},
	codedetail_edit_changes: {
		en: variant({ one: '{count} change', other: '{count} changes' }),
		pl: variant({ one: '{count} zmiana', few: '{count} zmiany', many: '{count} zmian', other: '{count} zmiany' })
	},
	analytics_bar_tooltip: {
		en: variant({ one: '{date}: {count} scan', other: '{date}: {count} scans' }, decl(['input date'])),
		pl: variant(
			{
				one: '{date}: {count} skan',
				few: '{date}: {count} skany',
				many: '{date}: {count} skanów',
				other: '{date}: {count} skanu'
			},
			decl(['input date'])
		)
	}
};

// (canonical file, fragment file) pairs per key
const FILES = {
	dash_scans: 'p2-core',
	codes_page_sub: 'p2-codes',
	camp_stat_codes: 'p2-camp',
	camp_stat_scans: 'p2-camp',
	codedetail_edit_changes: 'p2-detail',
	analytics_bar_tooltip: 'p2-rest'
};

const patchFile = (path, locale) => {
	const obj = JSON.parse(readFileSync(path, 'utf8'));
	let n = 0;
	for (const [key, byLocale] of Object.entries(PATCH)) {
		if (key in obj) {
			obj[key] = byLocale[locale];
			n++;
		}
	}
	if (n) {
		writeFileSync(path, JSON.stringify(obj, null, '\t') + '\n');
		console.log(`${path}: patched ${n}`);
	}
};

for (const locale of ['en', 'pl']) {
	patchFile(`messages/${locale}.json`, locale);
	const frags = new Set(Object.values(FILES));
	for (const frag of frags) patchFile(`messages/_fragments/${frag}.${locale}.json`, locale);
}
console.log('done');
