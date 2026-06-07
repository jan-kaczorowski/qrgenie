// Domain types — mirror docs/api.md. Shared by all frontend code.

export type Plan = 'free' | 'starter' | 'business' | 'agency';

export interface User {
	id: number;
	email: string;
	name: string;
	plan: Plan;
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
	id: number;
	from_value: string | null;
	to_value: string;
	created_at: string;
}

export interface QrCode {
	id: number;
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
	campaign_id?: number | null;
	landing_page_id?: number | null;
	created_at: string;
	updated_at: string;
	redirect_histories?: RedirectHistory[];
}

export interface Campaign {
	id: number;
	name: string;
	color: string;
	qr_codes_count: number;
	scan_count: number;
	created_at: string;
}

export type LandingTemplate = 'menu' | 'vcard' | 'pdf' | 'event' | 'payment';

export interface LandingPage {
	id: number;
	slug: string;
	template: LandingTemplate;
	title: string;
	data: Record<string, unknown>;
	published: boolean;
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
	top_codes: { id: number; name: string; scans: number }[];
	campaigns: { id: number; name: string; scans: number }[];
}
