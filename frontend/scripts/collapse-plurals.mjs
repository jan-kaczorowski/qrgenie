// Paraglide message-format@4 doesn't support ICU '#' inside plural variants.
// Collapse `{sel, plural, … other {TEXT}}` → TEXT with '#' → `{sel}`.
// (Proper Polish plural forms are added later via Paraglide's matcher syntax.)
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';

const collapse = (v) => {
	if (typeof v !== 'string') return v;
	const m = v.match(/^\{(\w+),\s*plural,.*?\bother\s*\{([^{}]*)\}\s*\}$/s);
	return m ? m[2].replace(/#/g, `{${m[1]}}`) : v;
};

const files = ['messages/en.json', 'messages/pl.json'];
if (existsSync('messages/_fragments'))
	for (const f of readdirSync('messages/_fragments').filter((f) => f.endsWith('.json')))
		files.push(`messages/_fragments/${f}`);

for (const f of files) {
	let obj;
	try {
		obj = JSON.parse(readFileSync(f, 'utf8'));
	} catch {
		console.log('SKIP (invalid JSON):', f);
		continue;
	}
	let n = 0;
	for (const k of Object.keys(obj)) {
		const nv = collapse(obj[k]);
		if (nv !== obj[k]) {
			obj[k] = nv;
			n++;
		}
	}
	if (n) {
		writeFileSync(f, JSON.stringify(obj, null, '\t') + '\n');
		console.log(`${f}: collapsed ${n}`);
	}
}
