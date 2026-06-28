// QR type catalogue, per-type content field schemas, and REAL payload encoders.
// This replaces the design's fake qr-engine.js with content that actually scans.
import type { QrType } from '$types';
import { BRAND } from '$lib/config/brand';
import { isPL } from '$lib/config/region';

export interface QrTypeDef {
	id: QrType;
	name: string;
	icon: string; // lucide icon name
	tag: string;
	dynamic: boolean; // supports dynamic (editable) mode
}

// The ten high-business-value types from the brief (no 30-type junk drawer).
export const QR_TYPES: QrTypeDef[] = [
	{ id: 'url', name: 'Website / URL', icon: 'link', tag: 'Link to any page', dynamic: true },
	{ id: 'pdf', name: 'PDF document', icon: 'file-text', tag: 'Menus, manuals, specs', dynamic: true },
	{ id: 'menu', name: 'Restaurant menu', icon: 'utensils', tag: 'Hosted, editable page', dynamic: true },
	{ id: 'vcard', name: 'vCard', icon: 'contact', tag: 'Save-to-contacts card', dynamic: true },
	{ id: 'wifi', name: 'WiFi', icon: 'wifi', tag: 'One-tap join', dynamic: false },
	{ id: 'whatsapp', name: 'WhatsApp', icon: 'message-circle', tag: 'Start a chat', dynamic: false },
	{ id: 'event', name: 'Event', icon: 'calendar', tag: 'Details + add to calendar', dynamic: true },
	{ id: 'links', name: 'Link page', icon: 'layout-list', tag: 'Link-in-bio style', dynamic: true },
	{ id: 'payment', name: 'Payment', icon: 'banknote', tag: 'Bank transfer QR', dynamic: false },
	{ id: 'text', name: 'Plain text', icon: 'type', tag: 'Any short message', dynamic: false }
];

export interface FieldDef {
	key: string;
	label: string;
	value?: string;
	placeholder?: string;
	area?: boolean;
	select?: string[];
	help?: string;
}

// Field schema per type, with believable demo values (mirrors design create.js).
export function fieldsFor(type: QrType): FieldDef[] {
	switch (type) {
		case 'url':
			return [{ key: 'url', label: 'Destination URL', value: `https://${BRAND.domain}/spring`, placeholder: 'https://…' }];
		case 'pdf':
			return [
				{ key: 'title', label: 'Document name', value: 'spring-menu-2025.pdf' },
				{ key: 'file_url', label: 'Hosted at', value: `https://${BRAND.domain}/d/9f2a1` }
			];
		case 'menu':
			return [
				{ key: 'restaurant', label: 'Restaurant name', value: 'Café Lumière' },
				{ key: 'url', label: 'Menu link or PDF', value: `https://${BRAND.domain}/cafe-lumiere` }
			];
		case 'vcard':
			return [
				{ key: 'name', label: 'Full name', value: 'Marta Kowalska' },
				{ key: 'role', label: 'Role', value: 'Founder' },
				{ key: 'company', label: 'Company', value: 'Northbridge Studio' },
				{ key: 'phone', label: 'Phone', value: '+48 600 120 340' },
				{ key: 'email', label: 'Email', value: 'marta@northbridge.co' },
				{ key: 'website', label: 'Website', value: 'https://northbridge.co' }
			];
		case 'wifi':
			return [
				{ key: 'ssid', label: 'Network name (SSID)', value: 'Cafe-Lumiere-Guest' },
				{ key: 'password', label: 'Password', value: 'lumiere2025' },
				{ key: 'security', label: 'Security', value: 'WPA2', select: ['WPA2', 'WPA3', 'WEP', 'nopass'] }
			];
		case 'whatsapp':
			return [
				{ key: 'phone', label: 'WhatsApp number', value: '+48 600 120 340' },
				{ key: 'message', label: 'Pre-filled message', value: 'Hi! I scanned your code.', area: true }
			];
		case 'event':
			return [
				{ key: 'title', label: 'Event title', value: 'Spring Launch Night' },
				{ key: 'starts_at', label: 'Date & time', value: '2025-06-14 19:00' },
				{ key: 'location', label: 'Location', value: 'Northbridge Studio, Warsaw' },
				{ key: 'registration_url', label: 'Registration link', value: `https://${BRAND.domain}/rsvp` }
			];
		case 'links':
			return [
				{ key: 'title', label: 'Page title', value: 'Northbridge Studio' },
				{
					key: 'links',
					label: 'Links (one per line: Label — url)',
					value: 'Website — https://northbridge.co\nInstagram — https://instagram.com/northbridge\nBook a call — https://cal.com/north',
					area: true
				}
			];
		case 'payment':
			// PL → Polish ZBP bank-transfer fields; EU → SEPA/EPC fields.
			return isPL
				? [
						{ key: 'payee', label: 'Recipient name (max 20)', value: 'Northbridge Sp. z o.o.' },
						{ key: 'iban', label: 'Account number (NRB / IBAN)', value: 'PL61109010140000071219814321' },
						{ key: 'amount', label: 'Amount (PLN) — 0 lets the payer enter it', value: '128.00' },
						{ key: 'reference', label: 'Transfer title (max 32)', value: 'FV 2025-0418' },
						{ key: 'nip', label: 'NIP (optional — required for companies)', value: '' }
					]
				: [
						{ key: 'payee', label: 'Payee', value: 'Northbridge Studio' },
						{ key: 'iban', label: 'IBAN', value: 'DE89370400440532013000' },
						{ key: 'amount', label: 'Amount (EUR)', value: '128.00' },
						{ key: 'reference', label: 'Reference', value: 'INV-0418' }
					];
		case 'text':
			return [
				{
					key: 'text',
					label: 'Text content',
					value: 'Thanks for scanning! Show this at the counter for 10% off.',
					area: true
				}
			];
		default:
			return [{ key: 'content', label: 'Content', value: '' }];
	}
}

const digits = (s: string) => (s || '').replace(/[^\d+]/g, '').replace(/^\+/, '');

function vcard(c: Record<string, string>): string {
	const lines = [
		'BEGIN:VCARD',
		'VERSION:3.0',
		c.name ? `N:${c.name}` : '',
		c.name ? `FN:${c.name}` : '',
		c.company ? `ORG:${c.company}` : '',
		c.role ? `TITLE:${c.role}` : '',
		c.phone ? `TEL;TYPE=CELL:${c.phone}` : '',
		c.email ? `EMAIL:${c.email}` : '',
		c.website ? `URL:${c.website}` : '',
		c.address ? `ADR:;;${c.address};;;;` : '',
		'END:VCARD'
	];
	return lines.filter(Boolean).join('\n');
}

// SEPA EPC069-12 "BCD" string for bank-transfer QR (scannable by EU/SEPA banking apps).
export function epcPayment(c: Record<string, string>): string {
	const amount = c.amount ? `EUR${Number(c.amount).toFixed(2)}` : '';
	return [
		'BCD',
		'002',
		'1',
		'SCT',
		'',
		(c.payee || '').slice(0, 70),
		(c.iban || '').replace(/\s/g, ''),
		amount,
		'',
		(c.reference || '').slice(0, 35),
		''
	].join('\n');
}

// Polish ZBP 2D bank-transfer string (recognised by PL banking apps: PKO IKO,
// mBank, ING, Santander, Pekao…). Pipe-delimited, 9 fields, per the ZBP
// recommendation: NIP | country | NRB(26) | amount(grosze,≥6 digits) |
// recipient name(≤20) | title(≤32) | reserved1 | reserved2 | reserved3.
export function zbpPayment(c: Record<string, string>): string {
	// NRB = 26-digit account; strip spaces and a leading 2-letter country prefix
	// (a Polish IBAN "PL61…" → NRB "61…").
	const nrb = (c.iban || c.account || '')
		.replace(/\s/g, '')
		.replace(/^[A-Za-z]{2}/, '')
		.slice(0, 26);
	const grosze = c.amount ? Math.round(Number(c.amount) * 100) : 0;
	const amount = String(Number.isFinite(grosze) ? grosze : 0).padStart(6, '0');
	const nip = (c.nip || '').replace(/\D/g, '');
	const name = (c.payee || '').trim().slice(0, 20);
	const title = (c.reference || c.title || '').trim().slice(0, 32);
	return [nip, 'PL', nrb, amount, name, title, '', '', ''].join('|');
}

/**
 * Build the string that the QR matrix should actually encode.
 * Dynamic codes encode the short URL (so the printed code never changes);
 * static codes encode the real payload for the type.
 */
export function encodeValue(
	type: QrType,
	content: Record<string, string>,
	mode: 'static' | 'dynamic',
	shortUrl?: string
): string {
	if (mode === 'dynamic' && shortUrl) return shortUrl;
	const c = content || {};
	switch (type) {
		case 'url':
			return c.url || '';
		case 'pdf':
			return c.file_url || c.title || '';
		case 'menu':
			return c.url || '';
		case 'vcard':
			return vcard(c);
		case 'wifi': {
			const sec = c.security === 'nopass' ? 'nopass' : c.security || 'WPA2';
			const esc = (v: string) => (v || '').replace(/([\\;,:"])/g, '\\$1');
			return `WIFI:T:${sec};S:${esc(c.ssid)};P:${sec === 'nopass' ? '' : esc(c.password)};;`;
		}
		case 'whatsapp':
			return `https://wa.me/${digits(c.phone)}${c.message ? `?text=${encodeURIComponent(c.message)}` : ''}`;
		case 'event': {
			const dt = (s: string) => (s || '').replace(/[-:]/g, '').replace(' ', 'T');
			return [
				'BEGIN:VEVENT',
				`SUMMARY:${c.title || ''}`,
				c.starts_at ? `DTSTART:${dt(c.starts_at)}00` : '',
				c.location ? `LOCATION:${c.location}` : '',
				c.registration_url ? `URL:${c.registration_url}` : '',
				'END:VEVENT'
			]
				.filter(Boolean)
				.join('\n');
		}
		case 'links':
			return c.links || c.title || '';
		case 'payment':
			return isPL ? zbpPayment(c) : epcPayment(c);
		case 'text':
			return c.text || '';
		default:
			return '';
	}
}
