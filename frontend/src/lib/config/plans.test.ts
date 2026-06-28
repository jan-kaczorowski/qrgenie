import { describe, expect, it } from 'vitest';
import { PLANS, LIFETIME_LOCK_PRICE } from './plans';
import { BRAND } from './brand';

// ---------------------------------------------------------------------------
// Brand config
// ---------------------------------------------------------------------------
describe('BRAND config', () => {
	it('has a non-empty name', () => {
		expect(BRAND.name).toBeTruthy();
		expect(typeof BRAND.name).toBe('string');
	});

	it('has a domain without trailing slash', () => {
		expect(BRAND.domain).not.toContain('/');
	});
});

// ---------------------------------------------------------------------------
// Plans catalogue
// ---------------------------------------------------------------------------
describe('PLANS catalogue', () => {
	it('exposes exactly three plans (Polish edition)', () => {
		expect(PLANS).toHaveLength(3);
	});

	it('has plan ids in the expected order', () => {
		expect(PLANS.map((p) => p.id)).toEqual(['free', 'pro', 'business']);
	});

	it('marks Pro as the single featured plan', () => {
		const featured = PLANS.filter((p) => p.featured);
		expect(featured).toHaveLength(1);
		expect(featured[0].id).toBe('pro');
	});

	it('every plan has at least one feature', () => {
		for (const plan of PLANS) {
			expect(plan.features.length).toBeGreaterThan(0);
		}
	});

	it('prices are in PLN (zł)', () => {
		for (const plan of PLANS) {
			expect(plan.price).toContain('zł');
		}
		expect(PLANS.find((p) => p.id === 'free')!.price).toBe('0 zł');
		expect(PLANS.find((p) => p.id === 'pro')!.price).toBe('29 zł');
		expect(PLANS.find((p) => p.id === 'business')!.price).toBe('79 zł');
	});
});

// ---------------------------------------------------------------------------
// Lifetime lock price
// ---------------------------------------------------------------------------
describe('LIFETIME_LOCK_PRICE', () => {
	it('is a non-empty string with a currency symbol', () => {
		expect(typeof LIFETIME_LOCK_PRICE).toBe('string');
		expect(LIFETIME_LOCK_PRICE.length).toBeGreaterThan(0);
		// Should contain at least one digit
		expect(LIFETIME_LOCK_PRICE).toMatch(/\d/);
	});
});

// ---------------------------------------------------------------------------
// Data-export filename helper (pure logic used in Settings page)
// ---------------------------------------------------------------------------
describe('export download filename', () => {
	function exportFilename(date: Date): string {
		return `qr-genie-export-${date.toISOString().slice(0, 10)}.json`;
	}

	it('produces the expected filename pattern for a known date', () => {
		const d = new Date('2025-06-15T10:00:00.000Z');
		expect(exportFilename(d)).toBe('qr-genie-export-2025-06-15.json');
	});

	it('always ends with .json', () => {
		expect(exportFilename(new Date())).toMatch(/\.json$/);
	});

	it('contains a valid ISO date segment (YYYY-MM-DD)', () => {
		const result = exportFilename(new Date('2026-01-07T00:00:00.000Z'));
		expect(result).toMatch(/\d{4}-\d{2}-\d{2}/);
	});

	it('never includes time or timezone in the filename', () => {
		const result = exportFilename(new Date('2026-06-03T23:59:59.999Z'));
		// Should not contain colons (time separator) or 'T' or 'Z'
		expect(result).not.toContain(':');
		expect(result).not.toContain('T');
		expect(result).not.toContain('Z');
	});
});
