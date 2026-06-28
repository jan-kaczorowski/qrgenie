// Instant in-browser QR preview using qr-code-styling, matched to the design's
// module styles (square / rounded / dots), brand gradient, and optional center
// logo. Encodes the SAME value the backend exports, so preview == download.
import type { ModuleStyle } from '$types';

export interface PreviewOptions {
	data: string;
	style: ModuleStyle;
	fg: string; // 'gradient' | '#hex'
	logo?: boolean;
	size?: number;
}

const GRADIENT = {
	type: 'linear' as const,
	rotation: 0.78, // ~155deg to mirror --gradient-mark
	colorStops: [
		{ offset: 0, color: '#01B5B1' },
		{ offset: 1, color: '#0066F8' }
	]
};

function dotType(style: ModuleStyle): 'square' | 'extra-rounded' | 'dots' {
	if (style === 'rounded') return 'extra-rounded';
	if (style === 'dots') return 'dots';
	return 'square';
}

function colorConfig(fg: string) {
	// Always specify BOTH keys: qr-code-styling's .update() deep-merges options,
	// so switching gradient→solid (or back) must explicitly clear the other mode,
	// otherwise a stale gradient/color sticks and the preview colour never changes.
	return fg === 'gradient'
		? { color: undefined, gradient: GRADIENT }
		: { color: fg, gradient: undefined };
}

/**
 * Create (browser-only) a QRCodeStyling instance. Returns null during SSR.
 * Callers `.append(el)` then `.update(opts)` on change.
 */
export async function createPreview(opts: PreviewOptions) {
	if (typeof window === 'undefined') return null;
	const { default: QRCodeStyling } = await import('qr-code-styling');
	const size = opts.size ?? 240;
	const dots = dotType(opts.style);
	return new QRCodeStyling({
		width: size,
		height: size,
		type: 'svg',
		data: opts.data || ' ',
		margin: 6,
		qrOptions: { errorCorrectionLevel: opts.logo ? 'H' : 'M' },
		dotsOptions: { type: dots, ...colorConfig(opts.fg) },
		cornersSquareOptions: { type: dots === 'dots' ? 'dot' : dots, ...colorConfig(opts.fg) },
		cornersDotOptions: { type: dots === 'dots' ? 'dot' : 'square', ...colorConfig(opts.fg) },
		backgroundOptions: { color: '#ffffff' },
		image: opts.logo ? '/qr-mark.svg' : undefined,
		imageOptions: { crossOrigin: 'anonymous', imageSize: 0.26, margin: 4, hideBackgroundDots: true }
	});
}

export function previewUpdateConfig(opts: PreviewOptions) {
	const dots = dotType(opts.style);
	return {
		data: opts.data || ' ',
		qrOptions: { errorCorrectionLevel: opts.logo ? ('H' as const) : ('M' as const) },
		dotsOptions: { type: dots, ...colorConfig(opts.fg) },
		cornersSquareOptions: { type: dots === 'dots' ? 'dot' : dots, ...colorConfig(opts.fg) },
		cornersDotOptions: { type: dots === 'dots' ? 'dot' : 'square', ...colorConfig(opts.fg) },
		image: opts.logo ? '/qr-mark.svg' : undefined
	};
}

/** Server-side export URL for authoritative, print-ready downloads. */
export function downloadUrl(format: 'svg' | 'png' | 'pdf', opts: PreviewOptions & { frame?: string }) {
	const q = new URLSearchParams({ data: opts.data, style: opts.style, fg: opts.fg });
	if (opts.frame) q.set('frame', opts.frame);
	if (opts.logo) q.set('logo', 'true');
	if (opts.size) q.set('size', String(opts.size));
	return `/api/v1/qr.${format}?${q.toString()}`;
}
