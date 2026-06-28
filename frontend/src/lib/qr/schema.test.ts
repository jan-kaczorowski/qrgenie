import { describe, expect, it } from 'vitest';
import { QR_TYPES, encodeValue, fieldsFor, zbpPayment, epcPayment } from './schema';
import { REGION } from '$lib/config/region';

describe('QR_TYPES catalogue', () => {
	it('exposes exactly the ten high-business-value types from the brief', () => {
		expect(QR_TYPES).toHaveLength(10);
		expect(QR_TYPES.map((t) => t.id)).toEqual([
			'url',
			'pdf',
			'menu',
			'vcard',
			'wifi',
			'whatsapp',
			'event',
			'links',
			'payment',
			'text'
		]);
	});

	it('marks the hosted/editable types as dynamic-capable', () => {
		const dyn = QR_TYPES.filter((t) => t.dynamic).map((t) => t.id);
		expect(dyn).toContain('url');
		expect(dyn).toContain('menu');
		expect(dyn).toContain('vcard');
		expect(QR_TYPES.find((t) => t.id === 'wifi')?.dynamic).toBe(false);
	});
});

describe('fieldsFor', () => {
	it('returns a content schema for every type', () => {
		for (const t of QR_TYPES) {
			expect(fieldsFor(t.id).length).toBeGreaterThan(0);
		}
	});
});

describe('encodeValue — dynamic mode', () => {
	it('encodes the short URL so the printed code never changes', () => {
		const short = 'https://qrgenie.io/r/abc1234';
		expect(encodeValue('url', { url: 'https://example.com' }, 'dynamic', short)).toBe(short);
		expect(encodeValue('menu', { url: 'https://x' }, 'dynamic', short)).toBe(short);
	});
});

describe('encodeValue — static payloads are real & scannable', () => {
	it('url', () => {
		expect(encodeValue('url', { url: 'https://example.com' }, 'static')).toBe('https://example.com');
	});

	it('wifi → WIFI: schema', () => {
		const out = encodeValue('wifi', { ssid: 'Cafe', password: 'pw', security: 'WPA2' }, 'static');
		expect(out).toBe('WIFI:T:WPA2;S:Cafe;P:pw;;');
	});

	it('wifi nopass omits the password', () => {
		const out = encodeValue('wifi', { ssid: 'Open', password: 'x', security: 'nopass' }, 'static');
		expect(out).toBe('WIFI:T:nopass;S:Open;P:;;');
	});

	it('vcard → BEGIN/END VCARD with key fields', () => {
		const out = encodeValue(
			'vcard',
			{ name: 'Marta Kowalska', email: 'm@x.co', phone: '+48 600' },
			'static'
		);
		expect(out).toMatch(/^BEGIN:VCARD/);
		expect(out).toMatch(/END:VCARD$/);
		expect(out).toContain('FN:Marta Kowalska');
		expect(out).toContain('EMAIL:m@x.co');
	});

	it('whatsapp → wa.me with digits only', () => {
		const out = encodeValue('whatsapp', { phone: '+48 600 120 340', message: 'Hi there' }, 'static');
		expect(out).toContain('https://wa.me/48600120340');
		expect(out).toContain('text=Hi%20there');
	});

	it('text passes through verbatim', () => {
		expect(encodeValue('text', { text: 'hello world' }, 'static')).toBe('hello world');
	});

	it('payment uses the region encoder (PL → ZBP, EU → EPC)', () => {
		const out = encodeValue(
			'payment',
			{ payee: 'Acme', iban: 'PL61109010140000071219814321', amount: '128.00', reference: 'FV 1' },
			'static'
		);
		if (REGION === 'PL') {
			expect(out.split('|')).toHaveLength(9); // ZBP is pipe-delimited
			expect(out.startsWith('|PL|')).toBe(true);
		} else {
			expect(out.split('\n')[0]).toBe('BCD'); // EPC
		}
	});
});

// ---------------------------------------------------------------------------
// Bank-transfer payment encoders (both standards, region-independent)
// ---------------------------------------------------------------------------
describe('zbpPayment (Polish ZBP 2D format)', () => {
	const base = {
		payee: 'Northbridge Studio', // 18 chars (≤ 20)
		iban: 'PL61109010140000071219814321',
		amount: '128.00',
		reference: 'FV 2025-0418'
	};

	it('emits 9 pipe-delimited fields per the ZBP spec', () => {
		expect(zbpPayment(base).split('|')).toHaveLength(9);
	});

	it('strips the country prefix to the 26-digit NRB and sets country PL', () => {
		const f = zbpPayment(base).split('|');
		expect(f[1]).toBe('PL');
		expect(f[2]).toBe('61109010140000071219814321'); // NRB, no "PL"
		expect(f[2]).toHaveLength(26);
	});

	it('encodes amount as zero-padded grosze (128.00 → 012800)', () => {
		expect(zbpPayment(base).split('|')[3]).toBe('012800');
	});

	it('amount 0 (payer enters it) → 000000', () => {
		expect(zbpPayment({ ...base, amount: '0' }).split('|')[3]).toBe('000000');
	});

	it('truncates name to 20 and title to 32 chars', () => {
		const f = zbpPayment({
			...base,
			payee: 'A'.repeat(40),
			reference: 'B'.repeat(50)
		}).split('|');
		expect(f[4]).toHaveLength(20);
		expect(f[5]).toHaveLength(32);
	});

	it('leaves NIP empty for individuals and digits-only when given', () => {
		expect(zbpPayment(base).split('|')[0]).toBe('');
		expect(zbpPayment({ ...base, nip: '123-456-78-90' }).split('|')[0]).toBe('1234567890');
	});

	it('matches the reference library output shape', () => {
		// |PL|<nrb>|<amount>|<name>|<title>|||
		expect(zbpPayment(base)).toBe(
			'|PL|61109010140000071219814321|012800|Northbridge Studio|FV 2025-0418|||'
		);
	});
});

describe('epcPayment (SEPA EPC069-12) — still available for EU', () => {
	it('emits the BCD header with EUR amount and IBAN', () => {
		const out = epcPayment({ payee: 'Acme', iban: 'DE89370400440532013000', amount: '128.00', reference: 'INV-1' });
		const lines = out.split('\n');
		expect(lines[0]).toBe('BCD');
		expect(lines[3]).toBe('SCT');
		expect(out).toContain('EUR128.00');
		expect(out).toContain('DE89370400440532013000');
	});
});
