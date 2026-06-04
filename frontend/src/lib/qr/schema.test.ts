import { describe, expect, it } from 'vitest';
import { QR_TYPES, encodeValue, fieldsFor } from './schema';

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

	it('payment → SEPA EPC (BCD) header with amount and IBAN', () => {
		const out = encodeValue(
			'payment',
			{ payee: 'Northbridge', iban: 'PL61109010140000071219814321', amount: '128.00', reference: 'INV-0418' },
			'static'
		);
		const lines = out.split('\n');
		expect(lines[0]).toBe('BCD');
		expect(lines[3]).toBe('SCT');
		expect(out).toContain('EUR128.00');
		expect(out).toContain('PL61109010140000071219814321');
	});

	it('text passes through verbatim', () => {
		expect(encodeValue('text', { text: 'hello world' }, 'static')).toBe('hello world');
	});
});
