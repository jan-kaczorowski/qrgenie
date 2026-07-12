// Domain types — mirror docs/api.md. Shared by all frontend code.

export type Plan = 'free' | 'pro' | 'business';

export type BuyerType = 'person' | 'company';

export interface User {
	id: string;
	email: string;
	name: string;
	plan: Plan;
	created_at: string;
	// M2 billing info fields (optional — absent on older serialised responses)
	buyer_type?: BuyerType;
	company_name?: string | null;
	nip?: string | null;
	street?: string | null;
	city?: string | null;
	zip?: string | null;
	countrycode?: string | null;
}

// M2: issued invoices surfaced in GET /api/v1/invoices
export interface Invoice {
	id: string;
	order_id: string;
	amount_cents: number;
	currency: string;
	status: 'succeeded' | 'refunded';
	invoice_id: string | null;
	document_url: string | null;
	correction_document_url: string | null;
	created_at: string;
}

export type QrType =
	| 'url'
	| 'pdf'
	| 'menu'
	| 'vcard'
	| 'wifi'
	| 'whatsapp'
	| 'event'
	| 'links'
	| 'payment'
	| 'text';

export type QrMode = 'static' | 'dynamic';
export type QrStatus = 'active' | 'paused' | 'safe_mode';
export type ModuleStyle = 'square' | 'rounded' | 'dots';

export interface QrDesign {
	fg: string; // 'gradient' | '#hex'
	style: ModuleStyle;
	frame_label: string;
	logo: boolean;
}

export interface RedirectHistory {
	id: string;
	from_value: string | null;
	to_value: string;
	created_at: string;
}

export interface QrCode {
	id: string;
	slug: string;
	name: string;
	qr_type: QrType;
	mode: QrMode;
	status: QrStatus;
	content: Record<string, unknown>;
	design: QrDesign;
	destination?: string | null;
	short_url: string;
	encoded_value: string;
	scan_count: number;
	last_scan_at: string | null;
	redirect_locked: boolean;
	campaign_id?: string | null;
	landing_page_id?: string | null;
	created_at: string;
	updated_at: string;
	redirect_histories?: RedirectHistory[];
}

export interface Campaign {
	id: string;
	name: string;
	color: string;
	qr_codes_count: number;
	scan_count: number;
	created_at: string;
}

export type LandingTemplate = 'menu' | 'vcard' | 'pdf' | 'event' | 'payment';

export interface LandingPage {
	id: string;
	slug: string;
	template: LandingTemplate;
	title: string;
	data: Record<string, unknown>;
	published: boolean;
	language?: string | null;
	public_url: string;
	file_url?: string | null;
	file_name?: string | null;
	created_at: string;
	updated_at: string;
}

export interface Analytics {
	totals: { scans: number; unique_scans: number; mobile_pct: number };
	series: { date: string; scans: number }[];
	top_countries: { name: string; scans: number; pct: number }[];
	devices: { type: 'mobile' | 'tablet' | 'desktop'; pct: number }[];
	top_codes: { id: string; name: string; scans: number }[];
	campaigns: { id: string; name: string; scans: number }[];
}
