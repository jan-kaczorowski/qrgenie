// QR type catalogue, per-type content field schemas, and REAL payload encoders.
// This replaces the design's fake qr-engine.js with content that actually scans.
import type { QrType } from '$types';
import { BRAND } from '$lib/config/brand';
import { isPL } from '$lib/config/region';
import { m } from '$lib/paraglide/messages';

export interface QrTypeDef {
	id: QrType;
	name: string;
	icon: string; // lucide icon name
	tag: string;
	dynamic: boolean; // supports dynamic (editable) mode
}

// The ten high-business-value types from the brief (no 30-type junk drawer).
export const QR_TYPES: QrTypeDef[] = [
	{ id: 'url', name: m.qrtype_url_name(), icon: 'link', tag: m.qrtype_url_tag(), dynamic: true },
	{ id: 'pdf', name: m.qrtype_pdf_name(), icon: 'file-text', tag: m.qrtype_pdf_tag(), dynamic: true },
	{ id: 'menu', name: m.qrtype_menu_name(), icon: 'utensils', tag: m.qrtype_menu_tag(), dynamic: true },
	{ id: 'vcard', name: m.qrtype_vcard_name(), icon: 'contact', tag: m.qrtype_vcard_tag(), dynamic: true },
	{ id: 'wifi', name: m.qrtype_wifi_name(), icon: 'wifi', tag: m.qrtype_wifi_tag(), dynamic: false },
	{ id: 'whatsapp', name: m.qrtype_whatsapp_name(), icon: 'message-circle', tag: m.qrtype_whatsapp_tag(), dynamic: false },
	{ id: 'event', name: m.qrtype_event_name(), icon: 'calendar', tag: m.qrtype_event_tag(), dynamic: true },
	{ id: 'links', name: m.qrtype_links_name(), icon: 'layout-list', tag: m.qrtype_links_tag(), dynamic: true },
	{ id: 'payment', name: m.qrtype_payment_name(), icon: 'banknote', tag: m.qrtype_payment_tag(), dynamic: false },
	{ id: 'text', name: m.qrtype_text_name(), icon: 'type', tag: m.qrtype_text_tag(), dynamic: false }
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
			return [{ key: 'url', label: m.field_url_url_label(), value: `https://${BRAND.domain}/spring`, placeholder: 'https://…' }];
		case 'pdf':
			return [
				{ key: 'title', label: m.field_pdf_title_label(), value: 'spring-menu-2025.pdf' },
				{ key: 'file_url', label: m.field_pdf_file_url_label(), value: `https://${BRAND.domain}/d/9f2a1` }
			];
		case 'menu':
			return [
				{ key: 'restaurant', label: m.field_menu_restaurant_label(), value: 'Café Lumière' },
				{ key: 'url', label: m.field_menu_url_label(), value: `https://${BRAND.domain}/cafe-lumiere` }
			];
		case 'vcard':
			return [
				{ key: 'name', label: m.field_vcard_name_label(), value: 'Marta Kowalska' },
				{ key: 'role', label: m.field_vcard_role_label(), value: 'Founder' },
				{ key: 'company', label: m.field_vcard_company_label(), value: 'Northbridge Studio' },
				{ key: 'phone', label: m.field_vcard_phone_label(), value: '+48 600 120 340' },
				{ key: 'email', label: m.field_vcard_email_label(), value: 'marta@northbridge.co' },
				{ key: 'website', label: m.field_vcard_website_label(), value: 'https://northbridge.co' }
			];
		case 'wifi':
			return [
				{ key: 'ssid', label: m.field_wifi_ssid_label(), value: 'Cafe-Lumiere-Guest' },
				{ key: 'password', label: m.field_wifi_password_label(), value: 'lumiere2025' },
				{ key: 'security', label: m.field_wifi_security_label(), value: 'WPA2', select: ['WPA2', 'WPA3', 'WEP', 'nopass'] }
			];
		case 'whatsapp':
			return [
				{ key: 'phone', label: m.field_whatsapp_phone_label(), value: '+48 600 120 340' },
				{ key: 'message', label: m.field_whatsapp_message_label(), value: 'Hi! I scanned your code.', area: true }
			];
		case 'event':
			return [
				{ key: 'title', label: m.field_event_title_label(), value: 'Spring Launch Night' },
				{ key: 'starts_at', label: m.field_event_starts_at_label(), value: '2025-06-14 19:00' },
				{ key: 'location', label: m.field_event_location_label(), value: 'Northbridge Studio, Warsaw' },
				{ key: 'registration_url', label: m.field_event_registration_url_label(), value: `https://${BRAND.domain}/rsvp` }
			];
		case 'links':
			return [
				{ key: 'title', label: m.field_links_title_label(), value: 'Northbridge Studio' },
				{
					key: 'links',
					label: m.field_links_links_label(),
					value: 'Website — https://northbridge.co\nInstagram — https://instagram.com/northbridge\nBook a call — https://cal.com/north',
					area: true
				}
			];
		case 'payment':
			// PL → Polish ZBP bank-transfer fields; EU → SEPA/EPC fields.
			return isPL
				? [
						{ key: 'payee', label: m.field_payment_pl_payee_label(), value: 'Northbridge Sp. z o.o.' },
						{ key: 'iban', label: m.field_payment_pl_iban_label(), value: 'PL61109010140000071219814321' },
						{ key: 'amount', label: m.field_payment_pl_amount_label(), value: '128.00' },
						{ key: 'reference', label: m.field_payment_pl_reference_label(), value: 'FV 2025-0418' },
						{ key: 'nip', label: m.field_payment_pl_nip_label(), value: '' }
					]
				: [
						{ key: 'payee', label: m.field_payment_eu_payee_label(), value: 'Northbridge Studio' },
						{ key: 'iban', label: m.field_payment_eu_iban_label(), value: 'DE89370400440532013000' },
						{ key: 'amount', label: m.field_payment_eu_amount_label(), value: '128.00' },
						{ key: 'reference', label: m.field_payment_eu_reference_label(), value: 'INV-0418' }
					];
		case 'text':
			return [
				{
					key: 'text',
					label: m.field_text_text_label(),
					value: 'Thanks for scanning! Show this at the counter for 10% off.',
					area: true
				}
			];
		default:
			return [{ key: 'content', label: m.field_default_content_label(), value: '' }];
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
