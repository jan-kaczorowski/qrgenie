// Merges per-page fragment catalogs (messages/_fragments/<ns>.{en,pl}.json,
// written by the translation agents) into the canonical messages/{locale}.json
// that Paraglide compiles. Run after the agents finish:  bun scripts/merge-messages.mjs
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';

const SCHEMA = 'https://inlang.com/schema/inlang-message-format';
const fragDir = 'messages/_fragments';

for (const locale of ['en', 'pl']) {
	const target = `messages/${locale}.json`;
	const base = existsSync(target) ? JSON.parse(readFileSync(target, 'utf8')) : { $schema: SCHEMA };
	let added = 0;
	if (existsSync(fragDir)) {
		for (const file of readdirSync(fragDir).filter((f) => f.endsWith(`.${locale}.json`)).sort()) {
			const frag = JSON.parse(readFileSync(`${fragDir}/${file}`, 'utf8'));
			delete frag.$schema;
			for (const [k, v] of Object.entries(frag)) {
				if (!(k in base)) added++;
				base[k] = v;
			}
		}
	}
	const ordered = { $schema: SCHEMA, ...base };
	delete ordered['$schema'];
	writeFileSync(target, JSON.stringify({ $schema: SCHEMA, ...ordered }, null, '\t') + '\n');
	console.log(`${locale}: ${Object.keys(base).length - 1} keys (+${added} merged)`);
}
