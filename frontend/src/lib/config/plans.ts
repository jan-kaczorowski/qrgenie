export const LIFETIME_LOCK_PRICE = '€49';

export interface PlanDef {
	id: 'free' | 'starter' | 'business' | 'agency';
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
		price: '€0',
		period: '/forever',
		desc: 'For one-off codes and trying things out.',
		featured: false,
		features: ['Unlimited static codes', 'PNG & SVG export', 'Basic customization', '2 dynamic codes']
	},
	{
		id: 'starter',
		name: 'Starter',
		price: '€7',
		period: '/month',
		desc: 'For freelancers and tiny businesses.',
		featured: false,
		features: [
			'5 dynamic codes',
			'1 hosted landing page',
			'Basic analytics',
			'Editable destinations',
			'Email support'
		]
	},
	{
		id: 'business',
		name: 'Business',
		price: '€19',
		period: '/month',
		desc: 'For teams running real print campaigns.',
		featured: true,
		features: [
			'30 dynamic codes',
			'10 landing pages',
			'Full analytics & CSV',
			'Menu, vCard, payment pages',
			'Campaigns & folders',
			'Priority support'
		]
	},
	{
		id: 'agency',
		name: 'Agency',
		price: '€49',
		period: '/month',
		desc: 'For studios managing many clients.',
		featured: false,
		features: [
			'150 dynamic codes',
			'Client folders & roles',
			'Branded PDF reports',
			'Custom domain',
			'Bulk CSV creation',
			'Dedicated support'
		]
	}
];
