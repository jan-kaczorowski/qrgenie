<script lang="ts">
	import { onMount, onDestroy, untrack } from 'svelte';
	import {
		Infinity as InfinityIcon,
		RefreshCw,
		Check,
		CheckCircle2,
		Download,
		ShieldCheck
	} from '@lucide/svelte';
	import { createPreview, previewUpdateConfig, downloadUrl } from '$qr/preview';
	import { QR_TYPES, fieldsFor, encodeValue } from '$qr/schema';
	import type { QrType, ModuleStyle } from '$types';
	import { BRAND } from '$lib/config/brand';

	interface Props {
		initialType?: QrType;
	}

	let { initialType = 'url' }: Props = $props();

	// State
	let mode = $state<'static' | 'dynamic'>('static');
	// Use a local variable initialized from the prop; won't react to prop changes (intentional)
	let activeType: QrType = $state('url');
	$effect.pre(() => { activeType = initialType; });
	let activeFg = $state('gradient');
	let activeStyle = $state<ModuleStyle>('square');
	let frameLabel = $state('SCAN ME');
	let logo = $state(false);
	let contentValues = $state<Record<string, string>>({});

	// QR preview
	let previewContainer: HTMLDivElement | null = $state(null);
	let qrInstance: any = null;

	function getFieldDefs() {
		return fieldsFor(activeType);
	}

	function initContent() {
		const defs = getFieldDefs();
		const next: Record<string, string> = {};
		for (const f of defs) {
			next[f.key] = contentValues[f.key] ?? f.value ?? '';
		}
		contentValues = next;
	}

	function getEncodedValue(): string {
		const val = encodeValue(activeType, contentValues, mode);
		return val || ' ';
	}

	async function initPreview() {
		if (!previewContainer) return;
		// Clear existing
		previewContainer.innerHTML = '';
		qrInstance = await createPreview({
			data: getEncodedValue(),
			style: activeStyle,
			fg: activeFg,
			logo,
			size: 220
		});
		if (qrInstance && previewContainer) {
			qrInstance.append(previewContainer);
		}
	}

	function updatePreview() {
		if (!qrInstance) return;
		qrInstance.update(
			previewUpdateConfig({
				data: getEncodedValue(),
				style: activeStyle,
				fg: activeFg,
				logo
			})
		);
	}

	$effect(() => {
		// Re-init content only when the type changes. initContent reads AND writes
		// contentValues, so it must be untracked or the effect loops on itself.
		activeType;
		untrack(() => initContent());
	});

	$effect(() => {
		// Reactive to any change in preview options
		activeFg;
		activeStyle;
		logo;
		frameLabel;
		// access contentValues to track changes
		JSON.stringify(contentValues);
		updatePreview();
	});

	onMount(async () => {
		initContent();
		await initPreview();
	});

	onDestroy(() => {
		qrInstance = null;
	});

	function selectType(type: QrType) {
		const typeDef = QR_TYPES.find((t) => t.id === type);
		// If switching to dynamic but type doesn't support it, revert to static
		if (mode === 'dynamic' && typeDef && !typeDef.dynamic) {
			mode = 'static';
		}
		activeType = type;
	}

	function setMode(m: 'static' | 'dynamic') {
		if (m === 'dynamic') {
			const typeDef = QR_TYPES.find((t) => t.id === activeType);
			if (!typeDef?.dynamic) {
				// switch to first dynamic type
				const first = QR_TYPES.find((t) => t.dynamic);
				if (first) activeType = first.id;
			}
		}
		mode = m;
	}

	const COLOR_PRESETS = [
		{ fg: 'gradient', bg: 'linear-gradient(155deg,#01B5B1,#0066F8)' },
		{ fg: '#030A17', bg: '#030A17' },
		{ fg: '#0176E4', bg: '#0176E4' },
		{ fg: '#00A471', bg: '#00A471' },
		{ fg: '#C8324B', bg: '#C8324B' },
		{ fg: '#6B4FD8', bg: '#6B4FD8' },
		{ fg: '#E1A85B', bg: '#E1A85B' }
	];

	function getDownloadUrl(format: 'svg' | 'png' | 'pdf') {
		return downloadUrl(format, {
			data: getEncodedValue(),
			style: activeStyle,
			fg: activeFg,
			frame: frameLabel || undefined,
			logo
		});
	}

	function typeDef(id: QrType) {
		return QR_TYPES.find((t) => t.id === id);
	}
</script>

<main class="create-main">
	<div class="container">
		<div class="create-head">
			<div>
				<h1 class="create-head__title">Create a QR code</h1>
				<p class="create-head__sub">
					Pick a type, add your content, make it yours — then download or make it editable after
					printing.
				</p>
			</div>
			<div class="mode-toggle">
				<span
					class="mode-toggle__opt {mode === 'static' ? 'is-active' : ''}"
					data-mode="static"
					onclick={() => setMode('static')}
					role="button"
					tabindex="0"
					onkeydown={(e) => e.key === 'Enter' && setMode('static')}
				>
					<InfinityIcon class="ic" /> Static · free forever
				</span>
				<span
					class="mode-toggle__opt {mode === 'dynamic' ? 'is-active' : ''}"
					data-mode="dynamic"
					onclick={() => setMode('dynamic')}
					role="button"
					tabindex="0"
					onkeydown={(e) => e.key === 'Enter' && setMode('dynamic')}
				>
					<RefreshCw class="ic" /> Dynamic · editable
				</span>
			</div>
		</div>

		<div class="create-grid">
			<!-- LEFT: controls -->
			<div class="create-controls">
				<!-- 1. TYPE -->
				<div class="panel">
					<div class="panel__head">
						<span class="panel__num">1</span>
						<span class="panel__title">Choose a type</span>
						<span class="panel__hint">· dot = supports dynamic</span>
					</div>
					<div class="panel__body">
						<div class="type-choose">
							{#each QR_TYPES as t}
								<div
									class="tchip {activeType === t.id ? 'is-active' : ''}"
									onclick={() => selectType(t.id)}
									role="button"
									tabindex="0"
									onkeydown={(e) => e.key === 'Enter' && selectType(t.id)}
								>
									{#if t.dynamic}
										<span class="tchip__dyn" title="Supports dynamic"></span>
									{/if}
									<span class="tchip__ic">
										{#if t.icon === 'link'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/><path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/></svg>
										{:else if t.icon === 'file-text'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M14.5 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7.5L14.5 2z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><line x1="10" y1="9" x2="8" y2="9"/></svg>
										{:else if t.icon === 'utensils'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3Zm0 0v7"/></svg>
										{:else if t.icon === 'contact'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="16" height="20" x="4" y="2" rx="2"/><path d="M10 10.3c0-1 .8-1.8 1.8-1.8 1 0 1.7.8 1.7 1.8s-.8 2-1.8 2.8L10 14"/><path d="M12 18h.01"/></svg>
										{:else if t.icon === 'wifi'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M5 12.55a11 11 0 0 1 14.08 0"/><path d="M1.42 9a16 16 0 0 1 21.16 0"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/></svg>
										{:else if t.icon === 'message-circle'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m3 21 1.9-5.7a8.5 8.5 0 1 1 3.8 3.8z"/></svg>
										{:else if t.icon === 'calendar'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="18" height="18" x="3" y="4" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>
										{:else if t.icon === 'layout-list'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/><path d="M14 4h7"/><path d="M14 9h7"/><path d="M14 15h7"/><path d="M14 20h7"/></svg>
										{:else if t.icon === 'banknote'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect width="20" height="12" x="2" y="6" rx="2"/><circle cx="12" cy="12" r="2"/><path d="M6 12h.01M18 12h.01"/></svg>
										{:else if t.icon === 'type'}
											<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="4 7 4 4 20 4 20 7"/><line x1="9" y1="20" x2="15" y2="20"/><line x1="12" y1="4" x2="12" y2="20"/></svg>
										{/if}
									</span>
									<span class="tchip__name">{t.name}</span>
								</div>
							{/each}
						</div>
					</div>
				</div>

				<!-- 2. CONTENT -->
				<div class="panel">
					<div class="panel__head">
						<span class="panel__num">2</span>
						<span class="panel__title">Add your content</span>
						<span class="panel__hint">{typeDef(activeType)?.name ?? ''}</span>
					</div>
					<div class="panel__body">
						<div class="cform">
							{#each getFieldDefs() as field}
								<div class="field">
									<label class="field__label">{field.label}</label>
									{#if field.select}
										<select
											class="field__input"
											bind:value={contentValues[field.key]}
										>
											{#each field.select as opt}
												<option value={opt} selected={opt === (contentValues[field.key] ?? field.value)}>{opt}</option>
											{/each}
										</select>
									{:else if field.area}
										<textarea
											class="field__input"
											spellcheck="false"
											rows="3"
											bind:value={contentValues[field.key]}
										></textarea>
									{:else}
										<input
											class="field__input"
											spellcheck="false"
											placeholder={field.placeholder ?? ''}
											bind:value={contentValues[field.key]}
										/>
									{/if}
									{#if field.help}
										<span class="field__help">{field.help}</span>
									{/if}
								</div>
							{/each}
						</div>
					</div>
				</div>

				<!-- 3. DESIGN -->
				<div class="panel">
					<div class="panel__head">
						<span class="panel__num">3</span>
						<span class="panel__title">Design it</span>
						<span class="panel__hint">optional</span>
					</div>
					<div class="panel__body">
						<div class="design-block">
							<div class="design-row">
								<span class="design-row__label">Code color</span>
								<div class="color-presets">
									{#each COLOR_PRESETS as cp}
										<span
											class="cpreset {activeFg === cp.fg ? 'is-active' : ''}"
											style="background:{cp.bg}"
											onclick={() => (activeFg = cp.fg)}
											role="button"
											tabindex="0"
											onkeydown={(e) => e.key === 'Enter' && (activeFg = cp.fg)}
										></span>
									{/each}
								</div>
							</div>
							<div class="design-row">
								<span class="design-row__label">Module style</span>
								<div class="style-grid">
									<span
										class="style-opt {activeStyle === 'square' ? 'is-active' : ''}"
										onclick={() => (activeStyle = 'square')}
										role="button"
										tabindex="0"
										onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'square')}
									>
										<svg viewBox="0 0 28 28"><g fill="currentColor"><rect x="3" y="3" width="6" height="6"/><rect x="11" y="3" width="6" height="6"/><rect x="3" y="11" width="6" height="6"/><rect x="19" y="19" width="6" height="6"/></g></svg>
										<span>Square</span>
									</span>
									<span
										class="style-opt {activeStyle === 'rounded' ? 'is-active' : ''}"
										onclick={() => (activeStyle = 'rounded')}
										role="button"
										tabindex="0"
										onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'rounded')}
									>
										<svg viewBox="0 0 28 28"><g fill="currentColor"><rect x="3" y="3" width="6" height="6" rx="2"/><rect x="11" y="3" width="6" height="6" rx="2"/><rect x="3" y="11" width="6" height="6" rx="2"/><rect x="19" y="19" width="6" height="6" rx="2"/></g></svg>
										<span>Rounded</span>
									</span>
									<span
										class="style-opt {activeStyle === 'dots' ? 'is-active' : ''}"
										onclick={() => (activeStyle = 'dots')}
										role="button"
										tabindex="0"
										onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'dots')}
									>
										<svg viewBox="0 0 28 28"><g fill="currentColor"><circle cx="6" cy="6" r="3"/><circle cx="14" cy="6" r="3"/><circle cx="6" cy="14" r="3"/><circle cx="22" cy="22" r="3"/></g></svg>
										<span>Dots</span>
									</span>
								</div>
							</div>
							<div class="design-row">
								<span class="design-row__label">Frame label</span>
								<input
									class="field__input"
									bind:value={frameLabel}
									spellcheck="false"
									maxlength="18"
								/>
								<span class="field__help">Shown under the code to boost scans. Leave blank to hide.</span>
							</div>
							<div class="design-row">
								<span class="design-row__label">Logo</span>
								<button
									class="toggle-row"
									type="button"
									style="text-align:left;cursor:pointer;width:100%;font-family:inherit"
									onclick={() => (logo = !logo)}
								>
									<span class="toggle-row__txt">
										Place {BRAND.name} mark in the center
										<small>For demo — upload your own on a paid plan.</small>
									</span>
									<span class="switch {logo ? 'is-on' : ''}"></span>
								</button>
							</div>
						</div>
					</div>
				</div>
			</div>

			<!-- RIGHT: preview rail -->
			<aside class="preview-rail">
				<div class="preview-card">
					<div class="preview-card__inner">
						<div class="preview-stage">
							<div class="preview-qr-wrap">
								<div
									bind:this={previewContainer}
									style="flex:1;min-height:0;display:flex;align-items:center;justify-content:center;"
								></div>
								{#if frameLabel.trim()}
									<div class="preview-frame-label">{frameLabel}</div>
								{/if}
							</div>
						</div>
						<div class="preview-meta" style="justify-content:center;margin-top:16px">
							{#if mode === 'dynamic'}
								<span class="tag-live">Dynamic</span>
								<span>Editable destination · scan tracking on</span>
							{:else}
								<span class="tag-static">Static</span>
								<span>Encoded once · never expires</span>
							{/if}
						</div>
					</div>
					<div class="preview-card__dl">
						<div class="dl-row">
							<a class="btn btn-ink btn-sm" href={getDownloadUrl('png')} download>
								<Download class="ic" /> PNG
							</a>
							<a class="btn btn-secondary btn-sm" href={getDownloadUrl('svg')} download>SVG</a>
							<a class="btn btn-secondary btn-sm" href={getDownloadUrl('pdf')} download>PDF</a>
						</div>
						<span class="format-note">High-resolution, print-ready · CMYK on paid plans</span>
					</div>
				</div>

				<div class="dyn-upsell {mode === 'dynamic' ? 'is-on' : ''}">
					{#if mode === 'dynamic'}
						<h4>
							<CheckCircle2 class="ic" style="color:#4ddfa9" /> Dynamic mode is on
						</h4>
						<p>
							You can change where this code points any time, schedule redirects, and watch scans
							roll in — all without reprinting.
						</p>
						<a class="btn btn-on-dark btn-sm" href="/signup" style="width:100%;text-align:center">
							Save to dashboard
						</a>
					{:else}
						<h4>
							<RefreshCw class="ic" /> Make it editable after printing
						</h4>
						<p>
							Switch to a dynamic code to change the destination any time, track scans, and never
							reprint. The printed code stays the same.
						</p>
						<button class="btn btn-on-dark btn-sm" onclick={() => setMode('dynamic')} style="width:100%">
							Make it dynamic
						</button>
					{/if}
				</div>

				<p class="create-foot-note">
					<ShieldCheck class="ic" /> No account needed to download a static code.
				</p>
			</aside>
		</div>
	</div>
</main>
