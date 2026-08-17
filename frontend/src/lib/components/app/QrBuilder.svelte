<script lang="ts">
	import { untrack } from 'svelte';
	import { QR_TYPES, fieldsFor, encodeValue } from '$qr/schema';
	import { downloadUrl } from '$qr/preview';
	import QrPreview from './QrPreview.svelte';
	import type { QrType, ModuleStyle, QrMode } from '$types';
	import { m } from '$lib/paraglide/messages';
	import {
		Link,
		FileText,
		Utensils,
		Contact,
		Wifi,
		MessageCircle,
		Calendar,
		LayoutList,
		Banknote,
		Type,
		Download,
		Zap,
		Lock,
		QrCode
	} from '@lucide/svelte';

	const iconMap: Record<QrType, typeof Link> = {
		url: Link,
		pdf: FileText,
		menu: Utensils,
		vcard: Contact,
		wifi: Wifi,
		whatsapp: MessageCircle,
		event: Calendar,
		links: LayoutList,
		payment: Banknote,
		text: Type
	};

	interface Props {
		mode?: QrMode;
		selectedType?: QrType;
		content?: Record<string, string>;
		design?: { fg: string; style: ModuleStyle; frame_label: string; logo: boolean };
		name?: string;
		onModeChange?: (newMode: QrMode) => void;
		onTypeChange?: (t: QrType) => void;
		onContentChange?: (c: Record<string, string>) => void;
		onDesignChange?: (d: { fg: string; style: ModuleStyle; frame_label: string; logo: boolean }) => void;
		onNameChange?: (n: string) => void;
	}

	let {
		mode = $bindable('static'),
		selectedType = $bindable('url'),
		content = $bindable({}),
		design = $bindable({ fg: 'gradient', style: 'square', frame_label: 'SCAN ME', logo: false }),
		name = $bindable(''),
		onModeChange,
		onTypeChange,
		onContentChange,
		onDesignChange,
		onNameChange
	}: Props = $props();

	const COLOR_PRESETS = $derived([
		{ fg: 'gradient', bg: 'linear-gradient(155deg,#01B5B1,#0066F8)', label: m.appui_builder_color_brand_gradient() },
		{ fg: '#030A17', bg: '#030A17', label: m.appui_builder_color_black() },
		{ fg: '#0176E4', bg: '#0176E4', label: m.appui_builder_color_blue() },
		{ fg: '#00A471', bg: '#00A471', label: m.appui_builder_color_green() },
		{ fg: '#C8324B', bg: '#C8324B', label: m.appui_builder_color_red() }
	]);

	let fields = $derived(fieldsFor(selectedType));

	let encodedValue = $derived(encodeValue(selectedType, content, mode, undefined));

	function setMode(newMode: QrMode) {
		mode = newMode;
		onModeChange?.(newMode);
	}

	function setType(t: QrType) {
		selectedType = t;
		content = {};
		onTypeChange?.(t);
		onContentChange?.({});
	}

	function updateContent(key: string, val: string) {
		content = { ...content, [key]: val };
		onContentChange?.(content);
	}

	function setFg(fg: string) {
		design = { ...design, fg };
		onDesignChange?.(design);
	}

	function setStyle(style: ModuleStyle) {
		design = { ...design, style };
		onDesignChange?.(design);
	}

	function toggleLogo() {
		design = { ...design, logo: !design.logo };
		onDesignChange?.(design);
	}

	function setFrameLabel(v: string) {
		design = { ...design, frame_label: v };
		onDesignChange?.(design);
	}

	function setName(v: string) {
		name = v;
		onNameChange?.(v);
	}

	// Seed content with field defaults when the type changes. Reads + writes
	// content, so untrack to depend only on selectedType (no self-invalidation).
	$effect(() => {
		selectedType;
		untrack(() => {
			const defaults: Record<string, string> = {};
			for (const f of fieldsFor(selectedType)) {
				if (f.value && !content[f.key]) defaults[f.key] = f.value;
			}
			if (Object.keys(defaults).length && !Object.keys(content).length) {
				content = defaults;
				onContentChange?.(content);
			}
		});
	});
</script>

<div class="qb">
	<!-- Mode toggle -->
	<div class="qb__mode">
		<div class="mode-toggle">
			<button
				class="mode-toggle__opt"
				class:is-active={mode === 'static'}
				onclick={() => setMode('static')}
			>
				<Lock size={15} class="ic" />
				{m.appui_builder_mode_static()}
			</button>
			<button
				class="mode-toggle__opt"
				class:is-active={mode === 'dynamic'}
				data-mode="dynamic"
				onclick={() => setMode('dynamic')}
			>
				<Zap size={15} class="ic" />
				{m.appui_builder_mode_dynamic()}
			</button>
		</div>
		{#if mode === 'dynamic'}
			<span class="qb__mode-hint">{m.appui_builder_mode_dynamic_hint()}</span>
		{/if}
	</div>

	<div class="qb__grid">
		<!-- Left: form panels -->
		<div class="qb__panels">
			<!-- Name -->
			<div class="panel">
				<div class="panel__head">
					<span class="panel__num">0</span>
					<span class="panel__title">{m.appui_builder_panel_name_title()}</span>
				</div>
				<div class="panel__body">
					<div class="field">
						<label class="field__label" for="qb-name">{m.appui_builder_name_label()}</label>
						<input
							id="qb-name"
							class="field__input"
							type="text"
							placeholder={m.appui_builder_name_placeholder()}
							value={name}
							oninput={(e) => setName(e.currentTarget.value)}
						/>
					</div>
				</div>
			</div>

			<!-- Type chooser -->
			<div class="panel">
				<div class="panel__head">
					<span class="panel__num">1</span>
					<span class="panel__title">{m.appui_builder_panel_type_title()}</span>
				</div>
				<div class="panel__body">
					<div class="type-choose">
						{#each QR_TYPES as t}
							{@const Icon = iconMap[t.id]}
							<button
								class="tchip"
								class:is-active={selectedType === t.id}
								onclick={() => setType(t.id)}
								title={t.tag}
							>
								{#if t.dynamic}
									<span class="tchip__dyn" title={m.appui_builder_type_supports_dynamic()}></span>
								{/if}
								<div class="tchip__ic">
									<Icon size={22} strokeWidth={2} />
								</div>
								<span class="tchip__name">{t.name}</span>
							</button>
						{/each}
					</div>
				</div>
			</div>

			<!-- Content fields -->
			<div class="panel">
				<div class="panel__head">
					<span class="panel__num">2</span>
					<span class="panel__title">{m.appui_builder_panel_content_title()}</span>
					{#if mode === 'dynamic' && !QR_TYPES.find((t) => t.id === selectedType)?.dynamic}
						<span class="panel__hint">{m.appui_builder_content_static_only()}</span>
					{/if}
				</div>
				<div class="panel__body">
					<div class="cform">
						{#each fields as f}
							<div class="field">
								<label class="field__label" for="qb-{f.key}">{f.label}</label>
								{#if f.select}
									<select
										id="qb-{f.key}"
										class="field__input"
										value={content[f.key] ?? f.value ?? ''}
										onchange={(e) => updateContent(f.key, e.currentTarget.value)}
									>
										{#each f.select as opt}
											<option value={opt}>{opt}</option>
										{/each}
									</select>
								{:else if f.area}
									<textarea
										id="qb-{f.key}"
										class="field__input"
										placeholder={f.placeholder ?? f.value}
										value={content[f.key] ?? f.value ?? ''}
										oninput={(e) => updateContent(f.key, e.currentTarget.value)}
									></textarea>
								{:else}
									<input
										id="qb-{f.key}"
										class="field__input"
										type="text"
										placeholder={f.placeholder ?? f.value}
										value={content[f.key] ?? f.value ?? ''}
										oninput={(e) => updateContent(f.key, e.currentTarget.value)}
									/>
								{/if}
								{#if f.help}
									<span class="field__help">{f.help}</span>
								{/if}
							</div>
						{/each}
					</div>
				</div>
			</div>

			<!-- Design panel -->
			<div class="panel">
				<div class="panel__head">
					<span class="panel__num">3</span>
					<span class="panel__title">{m.appui_builder_panel_design_title()}</span>
				</div>
				<div class="panel__body">
					<div class="design-block">
						<div class="design-row">
							<span class="design-row__label">{m.appui_builder_design_color_label()}</span>
							<div class="color-presets">
								{#each COLOR_PRESETS as preset}
									<button
										class="cpreset"
										class:is-active={design.fg === preset.fg}
										style="background: {preset.bg}"
										title={preset.label}
										onclick={() => setFg(preset.fg)}
									></button>
								{/each}
							</div>
						</div>

						<div class="design-row">
							<span class="design-row__label">{m.appui_builder_design_module_style_label()}</span>
							<div class="style-grid">
								<button
									class="style-opt"
									class:is-active={design.style === 'square'}
									onclick={() => setStyle('square')}
								>
									<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor">
										<rect x="3" y="3" width="5" height="5" /><rect
											x="10"
											y="3"
											width="5"
											height="5"
										/><rect x="3" y="10" width="5" height="5" /><rect
											x="16"
											y="16"
											width="5"
											height="5"
										/>
									</svg>
									<span style="font-size:11px;font-weight:600;color:var(--fg-2)">{m.appui_builder_design_style_square()}</span>
								</button>
								<button
									class="style-opt"
									class:is-active={design.style === 'rounded'}
									onclick={() => setStyle('rounded')}
								>
									<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor">
										<rect x="3" y="3" width="5" height="5" rx="1.5" /><rect
											x="10"
											y="3"
											width="5"
											height="5"
											rx="1.5"
										/><rect x="3" y="10" width="5" height="5" rx="1.5" /><rect
											x="16"
											y="16"
											width="5"
											height="5"
											rx="1.5"
										/>
									</svg>
									<span style="font-size:11px;font-weight:600;color:var(--fg-2)">{m.appui_builder_design_style_rounded()}</span>
								</button>
								<button
									class="style-opt"
									class:is-active={design.style === 'dots'}
									onclick={() => setStyle('dots')}
								>
									<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor">
										<circle cx="5.5" cy="5.5" r="2.5" /><circle
											cx="12.5"
											cy="5.5"
											r="2.5"
										/><circle cx="5.5" cy="12.5" r="2.5" /><circle
											cx="18.5"
											cy="18.5"
											r="2.5"
										/>
									</svg>
									<span style="font-size:11px;font-weight:600;color:var(--fg-2)">{m.appui_builder_design_style_dots()}</span>
								</button>
							</div>
						</div>

						<div class="design-row">
							<span class="design-row__label">{m.appui_builder_design_frame_label()}</span>
							<div class="field">
								<input
									class="field__input"
									type="text"
									placeholder="SCAN ME"
									value={design.frame_label}
									oninput={(e) => setFrameLabel(e.currentTarget.value)}
								/>
							</div>
						</div>

						<div class="design-row">
							<label class="qb-logo-row">
								<input
									type="checkbox"
									checked={design.logo}
									onchange={toggleLogo}
									class="checkbox"
								/>
								<span class="design-row__label" style="margin:0">{m.appui_builder_design_include_logo()}</span>
							</label>
						</div>
					</div>
				</div>
			</div>
		</div>

		<!-- Right: preview rail -->
		<div class="qb__rail">
			<div class="qb__preview app-card">
				<div class="qb__preview-head">
					<span class="builder__live"><span class="dot"></span> {m.appui_builder_preview_live()}</span>
				</div>
				{#if mode === 'dynamic'}
					<!-- A dynamic code's real QR encodes a short tracking link that only
					     exists after the code is saved (it needs a slug). Showing/downloading
					     a QR of the raw content here would print a code that bypasses tracking
					     — or, with an empty content field, a blank code that scans as gibberish.
					     So gate it: the scannable QR + downloads live on the code detail page. -->
					<div class="qb__pending">
						<QrCode size={30} class="qb__pending-ic" />
						<div class="qb__pending-title">{m.appui_builder_dynamic_pending_title()}</div>
						<p class="qb__pending-body">{m.appui_builder_dynamic_pending_body()}</p>
					</div>
				{:else}
					<div class="qb__preview-qr">
						<QrPreview
							data={encodedValue}
							style={design.style}
							fg={design.fg}
							logo={design.logo}
							size={200}
						/>
					</div>
					{#if design.frame_label}
						<div class="qb__frame-label">{design.frame_label}</div>
					{/if}
					<div class="qb__dl">
						<a
							href={downloadUrl('png', { data: encodedValue, style: design.style, fg: design.fg, logo: design.logo, frame: design.frame_label })}
							class="btn btn-ink btn-sm"
							download
						>
							<Download size={14} /> PNG
						</a>
						<a
							href={downloadUrl('svg', { data: encodedValue, style: design.style, fg: design.fg, logo: design.logo, frame: design.frame_label })}
							class="btn btn-secondary btn-sm"
							download
						>
							SVG
						</a>
						<a
							href={downloadUrl('pdf', { data: encodedValue, style: design.style, fg: design.fg, logo: design.logo, frame: design.frame_label })}
							class="btn btn-secondary btn-sm"
							download
						>
							PDF
						</a>
					</div>
				{/if}
			</div>
		</div>
	</div>
</div>

<style>
	.qb__mode {
		display: flex;
		align-items: center;
		gap: 16px;
		margin-bottom: 24px;
	}
	.qb__mode-hint {
		font-size: 13px;
		color: var(--accent);
		font-weight: 500;
	}

	.qb__grid {
		display: grid;
		grid-template-columns: 1fr 320px;
		gap: 28px;
		align-items: start;
	}

	.qb__panels {
		display: flex;
		flex-direction: column;
		gap: 0;
	}

	.qb__rail {
		position: sticky;
		top: 24px;
	}

	.qb__preview {
		padding: 22px;
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 16px;
	}

	.qb__preview-head {
		align-self: flex-start;
	}

	.qb__preview-qr {
		width: 200px;
		height: 200px;
		border-radius: var(--r-lg);
		border: 1px solid var(--border-default);
		background: #fff;
		display: flex;
		align-items: center;
		justify-content: center;
		overflow: hidden;
	}

	.qb__pending {
		width: 200px;
		border-radius: var(--r-lg);
		border: 1px dashed var(--border-default);
		background: var(--bg-sunken);
		padding: 22px 18px;
		display: flex;
		flex-direction: column;
		align-items: center;
		text-align: center;
		gap: 8px;
	}
	.qb__pending :global(.qb__pending-ic) {
		color: var(--fg-3);
	}
	.qb__pending-title {
		font-size: 13px;
		font-weight: 600;
		color: var(--ink);
	}
	.qb__pending-body {
		font-size: 12px;
		line-height: 1.45;
		color: var(--fg-3);
		margin: 0;
	}

	.qb__frame-label {
		font-size: 11px;
		font-weight: 700;
		letter-spacing: 0.14em;
		text-transform: uppercase;
		color: var(--fg-3);
		margin-top: -8px;
	}

	.qb__dl {
		display: flex;
		gap: 6px;
		width: 100%;
	}
	.qb__dl a {
		flex: 1;
	}

	.qb-logo-row {
		display: flex;
		align-items: center;
		gap: 10px;
		cursor: pointer;
	}

	@media (max-width: 960px) {
		.qb__grid {
			grid-template-columns: 1fr;
		}
		.qb__rail {
			position: static;
		}
	}
</style>
