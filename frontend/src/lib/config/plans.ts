// Single source of truth for pricing. Polish edition: PLN, three tiers.
// Consumed by the marketing /pricing page, the homepage pricing section, and
// the in-app /app/billing page.

import { m } from '$lib/paraglide/messages';

export const LIFETIME_LOCK_PRICE = '49 zł';

// Billed monthly; ~20% off on annual billing.
export const ANNUAL_DISCOUNT_NOTE = m.plan_annual_note();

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
		name: m.plan_free_name(),
		price: '0 zł',
		period: m.plan_free_period(),
		desc: m.plan_free_desc(),
		featured: false,
		features: [
			m.plan_free_feature_1(),
			m.plan_free_feature_2(),
			m.plan_free_feature_3(),
			m.plan_free_feature_4(),
			m.plan_free_feature_5(),
			m.plan_free_feature_6()
		]
	},
	{
		id: 'pro',
		name: m.plan_pro_name(),
		price: '29 zł',
		period: m.plan_pro_period(),
		desc: m.plan_pro_desc(),
		featured: true,
		features: [
			m.plan_pro_feature_1(),
			m.plan_pro_feature_2(),
			m.plan_pro_feature_3(),
			m.plan_pro_feature_4(),
			m.plan_pro_feature_5(),
			m.plan_pro_feature_6()
		]
	},
	{
		id: 'business',
		name: m.plan_business_name(),
		price: '79 zł',
		period: m.plan_business_period(),
		desc: m.plan_business_desc(),
		featured: false,
		features: [
			m.plan_business_feature_1(),
			m.plan_business_feature_2(),
			m.plan_business_feature_3(),
			m.plan_business_feature_4(),
			m.plan_business_feature_5(),
			m.plan_business_feature_6()
		]
	}
];
