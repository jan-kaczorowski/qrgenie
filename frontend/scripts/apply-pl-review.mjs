// One-off: apply verified native-Polish review corrections (legal + finance).
// Patches pl.json canonical AND any fragment that holds the key. Run once:
//   bun scripts/apply-pl-review.mjs
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';

// key -> corrected Polish value (each verified against the English source)
const FIX = {
	// Polish word order completes the sentence at the link; just punctuate it.
	privacy_s6_p_post: '.',
	gdpr_lawful_legint_text:
		'Agregowanie zanonimizowanych danych analitycznych dotyczących skanowań w celu ulepszania platformy i zapobiegania nadużyciom (art. 6 ust. 1 lit. f RODO). Oceniliśmy, że interesy te nie są nadrzędne wobec Twoich praw i wolności.',
	gdpr_export_intro:
		'{brand} udostępnia eksport danych zgodny z RODO dostępny jednym kliknięciem w sekcji Ustawienia → Eksportuj moje dane. Eksport to plik JSON zawierający:',
	cancel_commit_4_title: 'Dajemy Ci 30 dni na przemyślenie decyzji',
	cancel_state_export_body:
		'Pobierz obrazy kodów QR (PNG, SVG), historię celów przekierowań oraz statystyki skanowań w formacie CSV w dowolnym momencie — przed anulowaniem lub po nim. Nigdy nie przetrzymujemy Twoich danych jak zakładnika.',
	cancel_lock_h3: 'Dożywotnia blokada przekierowania — {price} jednorazowo',
	privacy_s8_p:
		'Usługa {brand} nie jest skierowana do dzieci poniżej 16. roku życia. Nie zbieramy świadomie danych od osób poniżej tego wieku. Jeśli uważasz, że tak się stało, prosimy o kontakt — niezwłocznie usuniemy takie dane.',
	privacy_s2_li_security:
		'Bezpieczeństwo i zapobieganie nadużyciom — wykrywanie nietypowych wzorców dostępu, zapobieganie spamowi i utrzymywanie bezpieczeństwa platformy.',
	privacy_s1_billing_p:
		'{brand} przechowuje wyłącznie identyfikator subskrypcji i informację o wybranym planie — nigdy nie mamy dostępu do pełnego numeru karty, kodu CVC ani danych bankowych, ani ich nie przechowujemy.',
	privacy_s1_logs_p:
		'Nasze serwery generują standardowe logi dostępu (metoda, ścieżka, kod statusu, czas odpowiedzi). Są one wykorzystywane do debugowania i monitorowania bezpieczeństwa oraz przechowywane przez maksymalnie 30 dni.',
	privacy_s1_account_p:
		'Podczas rejestracji w {brand} zbieramy Twoje imię i nazwisko, adres e-mail oraz zahaszowane hasło. Dane te służą do identyfikacji użytkownika, wysyłania ważnych wiadomości systemowych (potwierdzenia płatności, powiadomienia o bezpieczeństwie) oraz umożliwienia bezpiecznego logowania.',
	gdpr_subprocessors_postmark_purpose:
		'E-maile transakcyjne (potwierdzenia płatności, powiadomienia dotyczące konta)',
	// finance
	field_payment_eu_reference_label: 'Tytuł przelewu',
	// Pro/Business plan names stay English → keep Free English for consistency
	plan_free_name: 'Free'
};

const patch = (path) => {
	if (!existsSync(path)) return;
	const obj = JSON.parse(readFileSync(path, 'utf8'));
	let n = 0;
	for (const [k, v] of Object.entries(FIX)) {
		if (k in obj && obj[k] !== v) {
			obj[k] = v;
			n++;
		}
	}
	if (n) {
		writeFileSync(path, JSON.stringify(obj, null, '\t') + '\n');
		console.log(`${path}: ${n}`);
	}
};

patch('messages/pl.json');
if (existsSync('messages/_fragments'))
	for (const f of readdirSync('messages/_fragments').filter((f) => f.endsWith('.pl.json')))
		patch(`messages/_fragments/${f}`);
console.log('done');
