<script lang="ts">
	import { onMount } from 'svelte';
	import { landingPages, qrCodes } from '$api';
	import { ApiError } from '$api';
	import type { LandingPage, LandingTemplate, QrCode } from '$types';
	import EmptyState from '$components/app/EmptyState.svelte';
	import ErrorAlert from '$components/app/ErrorAlert.svelte';
	import {
		Plus,
		FileText,
		Utensils,
		Contact,
		Calendar,
		Banknote,
		Globe,
		Copy,
		ExternalLink,
		Pencil,
		Trash2,
		X,
		Check,
		Loader,
		ChevronDown,
		ChevronUp,
		Upload,
		Download,
		AlertCircle
	} from '@lucide/svelte';
	import { landingPages as lp } from '$api';
	import { m } from '$lib/paraglide/messages';
	import { currencyForLocale } from '$lib/config/locale';
	import { getLocale } from '$lib/paraglide/runtime';

	const TEMPLATES: { id: LandingTemplate; label: string; icon: typeof FileText; desc: string }[] = $derived([
		{ id: 'menu', label: m.landing_tpl_menu_label(), icon: Utensils, desc: m.landing_tpl_menu_desc() },
		{ id: 'vcard', label: m.landing_tpl_vcard_label(), icon: Contact, desc: m.landing_tpl_vcard_desc() },
		{ id: 'pdf', label: m.landing_tpl_pdf_label(), icon: FileText, desc: m.landing_tpl_pdf_desc() },
		{ id: 'event', label: m.landing_tpl_event_label(), icon: Calendar, desc: m.landing_tpl_event_desc() },
		{ id: 'payment', label: m.landing_tpl_payment_label(), icon: Banknote, desc: m.landing_tpl_payment_desc() }
	]);

	const TEMPLATE_ICONS: Record<LandingTemplate, typeof FileText> = {
		menu: Utensils,
		vcard: Contact,
		pdf: FileText,
		event: Calendar,
		payment: Banknote
	};

	let pages: LandingPage[] = $state([]);
	let qrList: QrCode[] = $state([]);
	let loading = $state(true);
	let error = $state('');
	let actionError = $state('');

	let showCreate = $state(false);
	let newTemplate = $state<LandingTemplate>('menu');
	let creating = $state(false);

	const LANGUAGES = [
		{ value: 'en', label: 'English' },
		{ value: 'pl', label: 'Polski' }
	];

	let editingId = $state<string | null>(null);
	let editData = $state<Record<string, unknown>>({});
	let editTitle = $state('');
	let editPublished = $state(false);
	let editLanguage = $state<string>('');
	let editBoundCode = $state<string | null>(null);
	let editSaving = $state(false);

	let busyIds = $state<Set<string>>(new Set());

	onMount(async () => {
		try {
			const [pagesData, codesData] = await Promise.all([
				landingPages.list(),
				qrCodes.list({ mode: 'dynamic' }).catch(() => [] as QrCode[])
			]);
			pages = pagesData;
			qrList = codesData;
		} catch (e) {
			error = e instanceof ApiError ? e.message : m.landing_load_error();
		} finally {
			loading = false;
		}
	});

	async function createPage() {
		creating = true;
		actionError = '';
		try {
			const tplDef = TEMPLATES.find((t) => t.id === newTemplate)!;
			const page = await landingPages.create({
				template: newTemplate,
				title: tplDef.label,
				data: defaultData(newTemplate),
				published: false
			});
			pages = [...pages, page];
			showCreate = false;
			startEdit(page);
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Create failed';
		} finally {
			creating = false;
		}
	}

	function defaultData(tpl: LandingTemplate): Record<string, unknown> {
		switch (tpl) {
			case 'menu': return { restaurant: '', hours: '', address: '', phone: '', sections: [] };
			case 'vcard': return { name: '', role: '', company: '', phone: '', email: '', website: '' };
			case 'pdf': return { title: '', file_url: '' };
			case 'event': return { title: '', starts_at: '', ends_at: '', location: '', registration_url: '' };
			case 'payment': return { payee: '', iban: '', amount: '', currency: currencyForLocale(getLocale()), reference: '' };
		}
	}

	function startEdit(page: LandingPage) {
		editingId = page.id;
		editTitle = page.title;
		editData = { ...(page.data as Record<string, unknown>) };
		editPublished = page.published;
		editLanguage = page.language ?? '';
		const bound = qrList.find((c) => c.landing_page_id === page.id);
		editBoundCode = bound ? bound.id : null;
	}

	async function saveEdit(page: LandingPage) {
		editSaving = true;
		actionError = '';
		try {
			const updated = await landingPages.update(page.id, {
				title: editTitle,
				data: editData,
				published: editPublished,
				language: editLanguage || null
			});
			pages = pages.map((p) => (p.id === page.id ? updated : p));
			if (editBoundCode !== null) {
				await qrCodes.update(editBoundCode, { landing_page_id: page.id });
				qrList = qrList.map((c) =>
					c.id === editBoundCode ? { ...c, landing_page_id: page.id } : c
				);
			}
			editingId = null;
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Save failed';
		} finally {
			editSaving = false;
		}
	}

	async function togglePublish(page: LandingPage) {
		busyIds = new Set([...busyIds, page.id]);
		try {
			const updated = await landingPages.update(page.id, { published: !page.published });
			pages = pages.map((p) => (p.id === page.id ? updated : p));
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Toggle failed';
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== page.id));
		}
	}

	async function doDelete(page: LandingPage) {
		if (!confirm(m.landing_confirm_delete({ title: page.title }))) return;
		busyIds = new Set([...busyIds, page.id]);
		try {
			await landingPages.destroy(page.id);
			pages = pages.filter((p) => p.id !== page.id);
		} catch (e) {
			actionError = e instanceof ApiError ? e.message : 'Delete failed';
		} finally {
			busyIds = new Set([...busyIds].filter((id) => id !== page.id));
		}
	}

	function copyUrl(url: string) {
		navigator.clipboard.writeText(url).catch(() => {});
	}

	function setDataField(key: string, val: unknown) {
		editData = { ...editData, [key]: val };
	}

	function getStr(key: string): string {
		return String(editData[key] ?? '');
	}

	// PDF file upload state — keyed by landing page id
	let fileUploading = $state<Set<string>>(new Set());
	let fileError = $state<Record<string, string>>({});

	async function uploadPdf(page: LandingPage, file: File) {
		if (!page.id) return;
		fileUploading = new Set([...fileUploading, page.id]);
		fileError = { ...fileError, [page.id]: '' };
		try {
			const updated = await lp.uploadFile(page.id, file);
			pages = pages.map((p) => (p.id === updated.id ? updated : p));
			// Also update in-edit state if we're editing this page
			if (editingId === page.id) {
				// reflect new file info without closing the editor
			}
		} catch (e) {
			fileError = { ...fileError, [page.id]: e instanceof Error ? e.message : 'Upload failed' };
		} finally {
			fileUploading = new Set([...fileUploading].filter((id) => id !== page.id));
		}
	}

	async function removePdf(page: LandingPage) {
		if (!page.id) return;
		fileUploading = new Set([...fileUploading, page.id]);
		fileError = { ...fileError, [page.id]: '' };
		try {
			const updated = await lp.removeFile(page.id);
			pages = pages.map((p) => (p.id === updated.id ? updated : p));
		} catch (e) {
			fileError = { ...fileError, [page.id]: e instanceof Error ? e.message : 'Remove failed' };
		} finally {
			fileUploading = new Set([...fileUploading].filter((id) => id !== page.id));
		}
	}

	function onPdfFileChange(page: LandingPage, e: Event) {
		const input = e.currentTarget as HTMLInputElement;
		const file = input.files?.[0];
		if (file) uploadPdf(page, file);
		// Reset input so same file can be re-selected after removal
		input.value = '';
	}
</script>

<div class="app-topbar">
	<div>
		<h1 class="page-title">{m.landing_page_title()}</h1>
		<p class="page-sub">{m.landing_page_sub()}</p>
	</div>
	<button class="btn btn-gradient" onclick={() => (showCreate = !showCreate)}>
		<Plus size={16} />
		{m.landing_btn_new()}
	</button>
</div>

{#if error}
	<ErrorAlert message={error} onclose={() => (error = '')} />
{/if}
{#if actionError}
	<ErrorAlert message={actionError} onclose={() => (actionError = '')} />
{/if}

{#if showCreate}
	<div class="app-card create-form">
		<div class="create-form__title">{m.landing_create_form_title()}</div>
		<div class="template-grid">
			{#each TEMPLATES as tpl}
				{@const Icon = tpl.icon}
				<button
					class="tpl-chip"
					class:is-active={newTemplate === tpl.id}
					onclick={() => (newTemplate = tpl.id)}
				>
					<div class="tpl-chip__ic">
						<Icon size={22} />
					</div>
					<div class="tpl-chip__name">{tpl.label}</div>
					<div class="tpl-chip__desc">{tpl.desc}</div>
				</button>
			{/each}
		</div>
		<div class="create-form__actions">
			<button class="btn btn-secondary btn-sm" onclick={() => (showCreate = false)}>{m.landing_btn_cancel()}</button>
			<button class="btn btn-gradient btn-sm" onclick={createPage} disabled={creating}>
				{#if creating}<Loader size={14} class="spin" />{/if}
				{m.landing_btn_create_page()}
			</button>
		</div>
	</div>
{/if}

{#if loading}
	<div class="pages-grid">
		{#each Array(3) as _}
			<div class="skeleton-page"></div>
		{/each}
	</div>
{:else if pages.length === 0}
	<div class="app-card">
		<EmptyState
			icon={FileText}
			title={m.landing_empty_title()}
			body={m.landing_empty_body()}
			cta={m.landing_empty_cta()}
			onclick={() => (showCreate = true)}
		/>
	</div>
{:else}
	<div class="pages-list">
		{#each pages as page}
			{@const TplIcon = TEMPLATE_ICONS[page.template]}
			<div class="page-card app-card" class:is-busy={busyIds.has(page.id)}>
				{#if editingId === page.id}
					<!-- Edit form -->
					<div class="page-edit">
						<div class="page-edit__header">
							<div class="page-edit__title">{m.landing_edit_header({ title: page.title })}</div>
							<div style="display:flex;gap:6px">
								<button class="btn btn-secondary btn-sm" onclick={() => (editingId = null)}>
									<X size={14} /> {m.landing_btn_cancel()}
								</button>
								<button class="btn btn-gradient btn-sm" onclick={() => saveEdit(page)} disabled={editSaving}>
									{#if editSaving}<Loader size={14} class="spin" />{:else}<Check size={14} />{/if}
									{m.landing_btn_save()}
								</button>
							</div>
						</div>

						<div class="page-edit__body">
							<!-- Common: title + published -->
							<div class="field">
								<label class="field__label" for="pe-title">{m.landing_field_page_title()}</label>
								<input id="pe-title" class="field__input" type="text" bind:value={editTitle} />
							</div>
							<label class="pe-toggle">
								<input type="checkbox" bind:checked={editPublished} />
								<span>{m.landing_field_published_toggle()}</span>
							</label>

							<div class="field">
								<label class="field__label" for="pe-lang">Page language</label>
								<select id="pe-lang" class="field__input" bind:value={editLanguage}>
									<option value="">Default</option>
									{#each LANGUAGES as lang}
										<option value={lang.value}>{lang.label}</option>
									{/each}
								</select>
							</div>

							<!-- Template-specific fields -->
							{#if page.template === 'menu'}
								<div class="field"><label class="field__label">{m.landing_field_restaurant_name()}</label>
									<input class="field__input" type="text" value={getStr('restaurant')} oninput={(e) => setDataField('restaurant', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_hours()}</label>
									<input class="field__input" type="text" placeholder="Mon–Sat 11–22" value={getStr('hours')} oninput={(e) => setDataField('hours', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_address()}</label>
									<input class="field__input" type="text" value={getStr('address')} oninput={(e) => setDataField('address', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_phone()}</label>
									<input class="field__input" type="text" value={getStr('phone')} oninput={(e) => setDataField('phone', e.currentTarget.value)} /></div>
							{:else if page.template === 'vcard'}
								<div class="field"><label class="field__label">{m.landing_field_full_name()}</label>
									<input class="field__input" type="text" value={getStr('name')} oninput={(e) => setDataField('name', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_role()}</label>
									<input class="field__input" type="text" value={getStr('role')} oninput={(e) => setDataField('role', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_company()}</label>
									<input class="field__input" type="text" value={getStr('company')} oninput={(e) => setDataField('company', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_phone()}</label>
									<input class="field__input" type="tel" value={getStr('phone')} oninput={(e) => setDataField('phone', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_email()}</label>
									<input class="field__input" type="email" value={getStr('email')} oninput={(e) => setDataField('email', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_website()}</label>
									<input class="field__input" type="url" value={getStr('website')} oninput={(e) => setDataField('website', e.currentTarget.value)} /></div>
							{:else if page.template === 'pdf'}
								<div class="field"><label class="field__label">{m.landing_field_doc_title()}</label>
									<input class="field__input" type="text" value={getStr('title')} oninput={(e) => setDataField('title', e.currentTarget.value)} /></div>
								<!-- PDF upload — only available after the page is saved (has an id) -->
								{#if page.id}
									<div class="pdf-upload-block">
										<div class="pdf-upload-block__label">
											<Upload size={13} />
											{m.landing_pdf_file_label()}
										</div>
										{#if page.file_name && page.file_url}
											<div class="pdf-file-row">
												<FileText size={15} class="pdf-file-icon" />
												<span class="pdf-file-name">{page.file_name}</span>
												<a href={page.file_url} target="_blank" rel="noopener" class="btn btn-secondary btn-sm" style="margin-left:auto">
													<Download size={13} />
													{m.landing_pdf_btn_download()}
												</a>
												<button
													class="btn btn-secondary btn-sm"
													onclick={() => removePdf(page)}
													disabled={fileUploading.has(page.id)}
												>
													{#if fileUploading.has(page.id)}<Loader size={13} class="spin" />{:else}<X size={13} />{/if}
													{m.landing_pdf_btn_remove()}
												</button>
											</div>
										{:else}
											<label class="pdf-upload-zone" class:is-busy={fileUploading.has(page.id)}>
												{#if fileUploading.has(page.id)}
													<Loader size={20} class="spin" />
													<span>{m.landing_pdf_uploading()}</span>
												{:else}
													<Upload size={20} />
													<span>{m.landing_pdf_upload_click()}</span>
													<span class="pdf-upload-hint">{m.landing_pdf_upload_hint()}</span>
												{/if}
												<input
													type="file"
													accept="application/pdf"
													style="display:none"
													onchange={(e) => onPdfFileChange(page, e)}
												/>
											</label>
										{/if}
										{#if fileError[page.id]}
											<div class="pdf-error">
												<AlertCircle size={13} />
												{fileError[page.id]}
											</div>
										{/if}
									</div>
								{:else}
									<div class="pdf-unsaved-hint">
										<AlertCircle size={13} />
										{m.landing_pdf_unsaved_hint()}
									</div>
								{/if}
							{:else if page.template === 'event'}
								<div class="field"><label class="field__label">{m.landing_field_event_title()}</label>
									<input class="field__input" type="text" value={getStr('title')} oninput={(e) => setDataField('title', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_starts_at()}</label>
									<input class="field__input" type="datetime-local" value={getStr('starts_at')} oninput={(e) => setDataField('starts_at', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_ends_at()}</label>
									<input class="field__input" type="datetime-local" value={getStr('ends_at')} oninput={(e) => setDataField('ends_at', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_location()}</label>
									<input class="field__input" type="text" value={getStr('location')} oninput={(e) => setDataField('location', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_registration_url()}</label>
									<input class="field__input" type="url" value={getStr('registration_url')} oninput={(e) => setDataField('registration_url', e.currentTarget.value)} /></div>
							{:else if page.template === 'payment'}
								<div class="field"><label class="field__label">{m.landing_field_payee_name()}</label>
									<input class="field__input" type="text" value={getStr('payee')} oninput={(e) => setDataField('payee', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_iban()}</label>
									<input class="field__input" type="text" placeholder="PL61…" value={getStr('iban')} oninput={(e) => setDataField('iban', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_amount()}</label>
									<input class="field__input" type="number" step="0.01" value={getStr('amount')} oninput={(e) => setDataField('amount', e.currentTarget.value)} /></div>
								<div class="field"><label class="field__label">{m.landing_field_reference()}</label>
									<input class="field__input" type="text" value={getStr('reference')} oninput={(e) => setDataField('reference', e.currentTarget.value)} /></div>
							{/if}

							<!-- Bind to dynamic code -->
							{#if qrList.length > 0}
								<div class="field">
									<label class="field__label" for="pe-code">{m.landing_field_bind_code()}</label>
									<select id="pe-code" class="field__input" bind:value={editBoundCode}>
										<option value={null}>{m.landing_field_bind_no_code()}</option>
										{#each qrList as c}
											<option value={c.id}>{c.name}</option>
										{/each}
									</select>
								</div>
							{/if}
						</div>
					</div>
				{:else}
					<!-- Card view -->
					<div class="page-card__header">
						<div class="page-card__icon">
							<TplIcon size={20} />
						</div>
						<div class="page-card__info">
							<div class="page-card__name">{page.title}</div>
							<div class="page-card__tpl">{page.template}</div>
						</div>
						<div style="display:flex;gap:4px;align-items:center;margin-left:auto">
							{#if page.published}
								<span class="tag-live">{m.landing_tag_published()}</span>
							{:else}
								<span class="tag-static">{m.landing_tag_draft()}</span>
							{/if}
						</div>
					</div>

					{#if page.published && page.public_url}
						<div class="page-url">
							<Globe size={13} />
							<a href={page.public_url} target="_blank" rel="noopener" class="page-url__link">
								{page.public_url}
							</a>
							<button class="icon-btn-sm" onclick={() => copyUrl(page.public_url)} title={m.landing_url_copy_title()}>
								<Copy size={13} />
							</button>
							<a href={page.public_url} target="_blank" rel="noopener" class="icon-btn-sm" title={m.landing_url_open_title()}>
								<ExternalLink size={13} />
							</a>
						</div>
					{/if}

					<div class="page-card__actions">
						<button
							class="btn btn-secondary btn-sm"
							onclick={() => togglePublish(page)}
							disabled={busyIds.has(page.id)}
						>
							{page.published ? m.landing_btn_unpublish() : m.landing_btn_publish()}
						</button>
						<button class="btn btn-secondary btn-sm" onclick={() => startEdit(page)}>
							<Pencil size={14} />
							{m.landing_btn_edit()}
						</button>
						<button
							class="icon-btn icon-btn--danger"
							onclick={() => doDelete(page)}
							disabled={busyIds.has(page.id)}
						>
							<Trash2 size={15} />
						</button>
					</div>
				{/if}
			</div>
		{/each}
	</div>
{/if}

<style>
	.page-title {
		font-size: 24px;
		font-weight: 600;
		color: var(--ink);
		letter-spacing: -0.015em;
		margin: 0;
	}
	.page-sub {
		font-size: 14px;
		color: var(--fg-3);
		margin: 4px 0 0;
	}

	.create-form {
		padding: 22px;
		margin-bottom: 20px;
	}
	.create-form__title {
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
		margin-bottom: 16px;
	}
	.create-form__actions {
		display: flex;
		gap: 8px;
		justify-content: flex-end;
		margin-top: 16px;
	}

	.template-grid {
		display: grid;
		grid-template-columns: repeat(auto-fill, minmax(160px, 1fr));
		gap: 12px;
	}
	.tpl-chip {
		display: flex;
		flex-direction: column;
		align-items: center;
		gap: 8px;
		padding: 18px 12px;
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		background: var(--bg-sunken);
		cursor: pointer;
		text-align: center;
		transition: all 150ms;
	}
	.tpl-chip:hover {
		border-color: var(--accent);
		background: #fff;
	}
	.tpl-chip.is-active {
		border-color: var(--accent);
		background: var(--accent-subtle);
		box-shadow: 0 0 0 1px var(--accent);
	}
	.tpl-chip__ic {
		width: 44px;
		height: 44px;
		border-radius: var(--r-md);
		background: var(--accent-subtle);
		color: var(--accent);
		display: flex;
		align-items: center;
		justify-content: center;
	}
	.tpl-chip.is-active .tpl-chip__ic {
		background: var(--gradient-brand);
		color: #fff;
	}
	.tpl-chip__name {
		font-size: 13px;
		font-weight: 600;
		color: var(--ink);
	}
	.tpl-chip__desc {
		font-size: 11.5px;
		color: var(--fg-3);
		line-height: 1.3;
	}

	.skeleton-page {
		height: 120px;
		border-radius: var(--r-xl);
		background: var(--bg-sunken);
		animation: pulse 1.4s ease-in-out infinite;
	}
	@keyframes pulse {
		0%, 100% { opacity: 1; }
		50% { opacity: 0.5; }
	}

	.pages-list {
		display: flex;
		flex-direction: column;
		gap: 14px;
	}
	.pages-grid {
		display: flex;
		flex-direction: column;
		gap: 14px;
	}

	.page-card {
		padding: 20px;
	}
	.page-card.is-busy {
		opacity: 0.6;
		pointer-events: none;
	}
	.page-card__header {
		display: flex;
		align-items: center;
		gap: 14px;
		margin-bottom: 12px;
	}
	.page-card__icon {
		width: 42px;
		height: 42px;
		border-radius: var(--r-md);
		background: var(--accent-subtle);
		color: var(--accent);
		display: flex;
		align-items: center;
		justify-content: center;
		flex-shrink: 0;
	}
	.page-card__info {
		flex: 1;
		min-width: 0;
	}
	.page-card__name {
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
	}
	.page-card__tpl {
		font-size: 11.5px;
		color: var(--fg-4);
		text-transform: uppercase;
		letter-spacing: 0.06em;
		font-weight: 600;
		margin-top: 2px;
	}
	.page-url {
		display: flex;
		align-items: center;
		gap: 7px;
		padding: 9px 12px;
		background: var(--bg-sunken);
		border-radius: var(--r-sm);
		margin-bottom: 12px;
		font-size: 13px;
		color: var(--fg-3);
	}
	.page-url__link {
		color: var(--accent);
		text-decoration: none;
		font-family: var(--font-mono);
		font-size: 12px;
		flex: 1;
		overflow: hidden;
		text-overflow: ellipsis;
		white-space: nowrap;
	}
	.page-url__link:hover {
		text-decoration: underline;
	}
	.icon-btn-sm {
		background: none;
		border: none;
		cursor: pointer;
		color: var(--fg-3);
		padding: 4px;
		border-radius: var(--r-xs);
		display: flex;
		align-items: center;
		transition: color 120ms;
		text-decoration: none;
	}
	.icon-btn-sm:hover {
		color: var(--ink);
	}
	.page-card__actions {
		display: flex;
		gap: 8px;
		align-items: center;
	}

	/* Edit form */
	.page-edit {
		display: flex;
		flex-direction: column;
		gap: 16px;
	}
	.page-edit__header {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 12px;
		flex-wrap: wrap;
	}
	.page-edit__title {
		font-size: 15px;
		font-weight: 600;
		color: var(--ink);
	}
	.page-edit__body {
		display: flex;
		flex-direction: column;
		gap: 14px;
	}
	.pe-toggle {
		display: flex;
		align-items: center;
		gap: 8px;
		font-size: 14px;
		color: var(--fg-1);
		cursor: pointer;
	}

	.icon-btn {
		display: flex;
		align-items: center;
		padding: 7px;
		border: none;
		background: none;
		border-radius: var(--r-sm);
		cursor: pointer;
		color: var(--fg-3);
		transition: all 120ms;
	}
	.icon-btn:hover {
		background: var(--bg-muted);
		color: var(--ink);
	}
	.icon-btn--danger:hover {
		background: var(--danger-subtle);
		color: var(--danger);
	}

	:global(.spin) {
		animation: spin 0.7s linear infinite;
	}
	@keyframes spin {
		to { transform: rotate(360deg); }
	}

	/* PDF upload */
	.pdf-upload-block {
		display: flex;
		flex-direction: column;
		gap: 8px;
	}
	.pdf-upload-block__label {
		display: flex;
		align-items: center;
		gap: 5px;
		font-size: 12px;
		font-weight: 600;
		color: var(--fg-2);
		letter-spacing: -0.005em;
	}
	.pdf-upload-zone {
		display: flex;
		flex-direction: column;
		align-items: center;
		justify-content: center;
		gap: 6px;
		padding: 22px 16px;
		border: 1.5px dashed var(--border-default);
		border-radius: var(--r-md);
		background: var(--bg-sunken);
		cursor: pointer;
		color: var(--fg-3);
		font-size: 13.5px;
		font-weight: 500;
		transition: border-color 140ms, background 140ms;
	}
	.pdf-upload-zone:hover:not(.is-busy) {
		border-color: var(--accent);
		background: var(--accent-subtle);
		color: var(--accent);
	}
	.pdf-upload-zone.is-busy {
		cursor: wait;
		opacity: 0.7;
	}
	.pdf-upload-hint {
		font-size: 11.5px;
		font-weight: 400;
		color: var(--fg-4);
	}
	.pdf-file-row {
		display: flex;
		align-items: center;
		gap: 8px;
		padding: 10px 12px;
		background: var(--bg-sunken);
		border: 1px solid var(--border-default);
		border-radius: var(--r-md);
		flex-wrap: wrap;
	}
	:global(.pdf-file-icon) {
		color: var(--fg-3);
		flex-shrink: 0;
	}
	.pdf-file-name {
		font-size: 13px;
		color: var(--fg-1);
		font-family: var(--font-mono);
		overflow: hidden;
		text-overflow: ellipsis;
		white-space: nowrap;
		flex: 1;
		min-width: 0;
	}
	.pdf-error {
		display: flex;
		align-items: center;
		gap: 6px;
		font-size: 13px;
		color: var(--danger);
		background: var(--danger-subtle);
		border-radius: var(--r-sm);
		padding: 8px 12px;
	}
	.pdf-unsaved-hint {
		display: flex;
		align-items: center;
		gap: 6px;
		font-size: 13px;
		color: var(--fg-3);
		background: var(--bg-sunken);
		border: 1px solid var(--border-subtle);
		border-radius: var(--r-sm);
		padding: 10px 12px;
	}
</style>
