<script lang="ts">
	import { onMount, onDestroy } from 'svelte';
	import { Link, Utensils, Contact, Wifi, FileText, Download } from '@lucide/svelte';
	import { createPreview, previewUpdateConfig, downloadUrl } from '$qr/preview';
	import { encodeValue } from '$qr/schema';
	import type { QrType, ModuleStyle } from '$types';
	import { BRAND } from '$lib/config/brand';
	import { m } from '$lib/paraglide/messages';

	// Builder tabs for the hero card
	const TABS: { type: QrType; label: string; icon: any }[] = [
		{ type: 'url', label: 'URL', icon: Link },
		{ type: 'menu', label: 'Menu', icon: Utensils },
		{ type: 'vcard', label: 'vCard', icon: Contact },
		{ type: 'wifi', label: 'WiFi', icon: Wifi },
		{ type: 'pdf', label: 'PDF', icon: FileText }
	];

	const TYPE_FIELD_LABELS: Record<string, { label: string; value: string }> = {
		url: { label: 'Destination URL', value: `https://${BRAND.domain}/spring-menu` },
		menu: { label: 'Menu page link', value: `https://${BRAND.domain}/cafe-lumiere` },
		vcard: { label: 'Full name', value: 'Marta Kowalska' },
		wifi: { label: 'Network name (SSID)', value: 'Cafe-Lumiere-Guest' },
		pdf: { label: 'PDF document', value: 'spring-menu-2025.pdf' }
	};

	const SWATCHES = [
		{ fg: 'gradient', bg: 'linear-gradient(155deg,#01B5B1,#0066F8)' },
		{ fg: '#030A17', bg: '#030A17' },
		{ fg: '#0176E4', bg: '#0176E4' },
		{ fg: '#00A471', bg: '#00A471' },
		{ fg: '#C8324B', bg: '#C8324B' }
	];

	let activeType = $state<QrType>('url');
	let activeFg = $state('gradient');
	let activeStyle = $state<ModuleStyle>('square');
	let fieldValue = $state(`https://${BRAND.domain}/spring-menu`);

	let qrContainer: HTMLDivElement | null = $state(null);
	// $state so that assigning it in onMount re-runs the effect below.
	let qrInstance: any = $state(null);

	$effect(() => {
		// Track every input with bare references FIRST so the dependencies are
		// registered unconditionally — even on the initial run when qrInstance is
		// still null (created async in onMount). Reading them only as arguments to
		// the update() call gets optimized behind the guard in production builds,
		// so style/colour changes never re-triggered the effect. (Same pattern as
		// GeneratorWorkspace.)
		activeType;
		activeStyle;
		activeFg;
		fieldValue;
		if (qrContainer && qrInstance) {
			const val = encodeValue(activeType, { url: fieldValue, ssid: fieldValue, name: fieldValue, file_url: fieldValue }, 'static');
			qrInstance.update(previewUpdateConfig({ data: val || ' ', style: activeStyle, fg: activeFg }));
		}
	});

	onMount(async () => {
		if (!qrContainer) return;
		const val = encodeValue('url', { url: fieldValue }, 'static');
		qrInstance = await createPreview({ data: val || ' ', style: 'square', fg: 'gradient', size: 200 });
		if (qrInstance && qrContainer) {
			qrInstance.append(qrContainer);
		}
	});

	onDestroy(() => {
		qrInstance = null;
	});

	function selectType(type: QrType) {
		activeType = type;
		const meta = TYPE_FIELD_LABELS[type];
		if (meta) fieldValue = meta.value;
	}

	function getContentRecord(): Record<string, string> {
		switch (activeType) {
			case 'url': return { url: fieldValue };
			case 'menu': return { url: fieldValue };
			case 'vcard': return { name: fieldValue };
			case 'wifi': return { ssid: fieldValue };
			case 'pdf': return { file_url: fieldValue };
			default: return { url: fieldValue };
		}
	}

	function getDownloadUrl(format: 'png' | 'svg') {
		const val = encodeValue(activeType, getContentRecord(), 'static');
		return downloadUrl(format, { data: val || ' ', style: activeStyle, fg: activeFg });
	}
</script>

<div class="builder" id="builder">
	<div class="builder__head">
		<span class="builder__title">
			<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="var(--accent)" stroke-width="2" style="display:inline-block;vertical-align:-2px">
				<path d="m12 3-1.912 5.813a2 2 0 0 1-1.275 1.275L3 12l5.813 1.912a2 2 0 0 1 1.275 1.275L12 21l1.912-5.813a2 2 0 0 1 1.275-1.275L21 12l-5.813-1.912a2 2 0 0 1-1.275-1.275L12 3Z"/>
			</svg>
			{m.gen_builder_title()}
		</span>
		<span class="builder__live"><span class="dot"></span> {m.gen_builder_live()}</span>
	</div>

	<div class="builder__tabs">
		{#each TABS as tab}
			<span
				class="btab {activeType === tab.type ? 'is-active' : ''}"
				onclick={() => selectType(tab.type)}
				role="button"
				tabindex="0"
				onkeydown={(e) => e.key === 'Enter' && selectType(tab.type)}
			>
				<tab.icon class="ic" />
				{tab.label}
			</span>
		{/each}
	</div>

	<div class="builder__body">
		<div class="builder__form">
			<div class="field">
				<label class="field__label">{TYPE_FIELD_LABELS[activeType]?.label ?? 'Content'}</label>
				<input class="field__input" bind:value={fieldValue} spellcheck="false" />
			</div>
			<div class="field">
				<label class="field__label">{m.gen_builder_frame_label()}</label>
				<input class="field__input" value="SCAN TO VIEW" spellcheck="false" />
			</div>
			<div class="cust">
				<span class="cust__label">{m.gen_builder_color()}</span>
				<div class="swatches">
					{#each SWATCHES as sw}
						<span
							class="swatch {activeFg === sw.fg ? 'is-active' : ''}"
							style="background:{sw.bg}"
							onclick={() => (activeFg = sw.fg)}
							role="button"
							tabindex="0"
							onkeydown={(e) => e.key === 'Enter' && (activeFg = sw.fg)}
						></span>
					{/each}
				</div>
			</div>
			<div class="cust">
				<span class="cust__label">{m.gen_builder_module_style()}</span>
				<div class="style-row">
					<span
						class="style-chip {activeStyle === 'square' ? 'is-active' : ''}"
						title="Square"
						onclick={() => (activeStyle = 'square')}
						role="button"
						tabindex="0"
						onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'square')}
					>
						<svg viewBox="0 0 24 24"><g fill="currentColor"><rect x="3" y="3" width="5" height="5"/><rect x="10" y="3" width="5" height="5"/><rect x="3" y="10" width="5" height="5"/><rect x="16" y="16" width="5" height="5"/></g></svg>
					</span>
					<span
						class="style-chip {activeStyle === 'rounded' ? 'is-active' : ''}"
						title="Rounded"
						onclick={() => (activeStyle = 'rounded')}
						role="button"
						tabindex="0"
						onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'rounded')}
					>
						<svg viewBox="0 0 24 24"><g fill="currentColor"><rect x="3" y="3" width="5" height="5" rx="1.6"/><rect x="10" y="3" width="5" height="5" rx="1.6"/><rect x="3" y="10" width="5" height="5" rx="1.6"/><rect x="16" y="16" width="5" height="5" rx="1.6"/></g></svg>
					</span>
					<span
						class="style-chip {activeStyle === 'dots' ? 'is-active' : ''}"
						title="Dots"
						onclick={() => (activeStyle = 'dots')}
						role="button"
						tabindex="0"
						onkeydown={(e) => e.key === 'Enter' && (activeStyle = 'dots')}
					>
						<svg viewBox="0 0 24 24"><g fill="currentColor"><circle cx="5.5" cy="5.5" r="2.5"/><circle cx="12.5" cy="5.5" r="2.5"/><circle cx="5.5" cy="12.5" r="2.5"/><circle cx="18.5" cy="18.5" r="2.5"/></g></svg>
					</span>
				</div>
			</div>
		</div>

		<div class="qr-preview">
			<div class="qr-frame">
				<div bind:this={qrContainer} style="width:100%;height:100%;display:flex;align-items:center;justify-content:center;"></div>
			</div>
			<div class="qr-dl">
				<a class="btn btn-ink btn-sm" href={getDownloadUrl('png')} download style="flex:1">
					<Download class="ic" /> PNG
				</a>
				<a class="btn btn-secondary btn-sm" href={getDownloadUrl('svg')} download style="flex:1">SVG</a>
			</div>
			<span class="qr-cap">{m.gen_builder_editable_cta()}</span>
		</div>
	</div>
</div>
