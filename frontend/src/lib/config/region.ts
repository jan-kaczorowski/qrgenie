// Instance region. Controls the bank-transfer QR standard + currency.
//   PL → Polish ZBP 2D bank-transfer QR (recognised by PL banking apps), PLN.
//   EU → SEPA EPC069-12 QR (Giropay-style, recognised across the SEPA zone), EUR.
//
// This instance is set for PL. Switch by setting VITE_QRGENIE_REGION at build
// time (or changing the default below). The backend has a mirror setting
// (config/initializers/region.rb / QRGENIE_REGION env) — keep them in sync.

export type Region = 'PL' | 'EU';

const envRegion = import.meta.env?.VITE_QRGENIE_REGION as Region | undefined;

export const REGION: Region = envRegion === 'EU' || envRegion === 'PL' ? envRegion : 'PL';

export const REGION_CONFIG = {
	PL: { currency: 'PLN', currencySymbol: 'zł', paymentStandard: 'zbp' as const, country: 'PL' },
	EU: { currency: 'EUR', currencySymbol: '€', paymentStandard: 'epc' as const, country: '' }
} as const;

export const currentRegion = REGION_CONFIG[REGION];

export const isPL = REGION === 'PL';
