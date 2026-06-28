// Single source of truth for pricing. Polish edition: PLN, three tiers.
// Consumed by the marketing /pricing page, the homepage pricing section, and
// the in-app /app/billing page.

export const LIFETIME_LOCK_PRICE = '49 zł';

// Billed monthly; ~20% off on annual billing.
export const ANNUAL_DISCOUNT_NOTE = 'Save ~20% billed annually';

export interface PlanDef {
	id: 'free' | 'pro' | 'business';
	name: string;
	price: string;
	period: string;
	desc: string;
	featured: boolean;
	features: string[];
}

export const PLANS: PlanDef[] = [
	{
		id: 'free',
		name: 'Free',
		price: '0 zł',
		period: '/forever',
		desc: 'Try it out — codes that never expire.',
		featured: false,
		features: [
			'Unlimited static codes',
			'All QR types, incl. bank transfer',
			'2 permanent dynamic codes',
			'Logo & colour customisation',
			'PNG download',
			'Basic scan count'
		]
	},
	{
		id: 'pro',
		name: 'Pro',
		price: '29 zł',
		period: '/mo',
		desc: 'For freelancers and small businesses.',
		featured: true,
		features: [
			'25 dynamic codes',
			'Full scan analytics',
			'SVG & EPS export',
			'Hosted landing pages',
			'API access — 1,000 req/mo',
			'Email support'
		]
	},
	{
		id: 'business',
		name: 'Business',
		price: '79 zł',
		period: '/mo',
		desc: 'For agencies and larger SMBs.',
		featured: false,
		features: [
			'Unlimited dynamic codes',
			'Bulk CSV creation (500/batch)',
			'Custom domain redirect',
			'API access — 10,000 req/mo',
			'White-label (on request)',
			'Priority support'
		]
	}
];
