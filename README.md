# PPSV

PPSV - People Personal Stars Valuation
Slogan Ufficiale: Lo standard dell'eccellenza, dove il talento incontra il prestigio.
Modello di Business: Piattaforma di matching e certificazione meritocratica per il settore della ristorazione, degli eventi e dell'accoglienza.

1. Visione e Filosofia del Progetto
PPSV nasce per scardinare il vecchio concetto di curriculum cartaceo, sostituendolo con un "Passaporto delle Stelle" digitale e dinamico. L'obiettivo è duplice: dare ai lavoratori una reputazione portatile basata sul merito reale sul campo e offrire ai datori di lavoro un accesso rapido all'eccellenza senza burocrazia, garantendo al contempo ai locali una vetrina pubblicitaria di prestigio.
Il sistema è inclusivo e meritocratico: accoglie sia chi desidera iniziare o arrotondare partendo dalle mansioni di supporto (livello Entry), sia i professionisti affermati e i manager degli eventi ad alto budget (livello Elite).

2. Le Categorie di Carriera (Inclusività dal Basso verso l'Alto)
Per permettere la coesistenza di diverse figure professionali senza intaccare il posizionamento di alto livello, l'app è strutturata su tre fasce:
Livello
Target Professionale
Logica di Tariffa
Obiettivo nell'App
 
Entry
Aiuto camerieri, runner, baristi junior, studenti o lavoratori occasionali.
Tariffe base/giornaliere (es. €50 - €70 a prestazione).
Arrotondare, fare esperienza e accumulare le prime stelle per crescere.
Pro
Camerieri esperti, barman professionisti, hostess d'accoglienza con standing elevato.
Tariffe di mercato professionali (orarie o a servizio).
Consolidare la reputazione e accedere ai locali più prestigiosi della città.
Elite / Master
Wedding Planner, Event Director, Maître d'hotel, Sommelier, Chef a domicilio.
Tariffe ad alto budget basate sulla complessità (es. €2.500 - €5.000 a evento).
Gestire la regia di prestazioni incisive ed eventi esclusivi.


3. Funzionalità Chiave dell'Applicazione
Profili Multi-Servizio: Un utente può attivare più schede prestazione nello stesso profilo (es. una scheda come Wedding Planner con tariffa a budget e una scheda come Cameriere d'élite con tariffa a prestazione), ognuna con foto e recensioni specifiche.
Vetrina Pubblicitaria per i Locali: Chi ingaggia ha massima libertà sui dati personali (può rimanere anonimo per privacy). Se sceglie la visibilità, il locale diventa partner commerciale: il suo marchio appare legato ai lavoratori a 5 stelle, ottenendo pubblicità gratuita e certificando la qualità del proprio staff di fronte ai commensali.
PPSV Match (Algoritmo Invertito): Gli alberghi o i ristoranti possono inserire un annuncio con il budget bloccato (es. "Cerco Wedding Planner, budget €3.500"). L'algoritmo propone l'ingaggio solo ai profili compatibili per stelle, livello e range di prezzo, eliminando le aste al ribasso e premiando il merito.

4. Sicurezza e Validazione Antisofisticazione
Per garantire la veridicità totale delle valutazioni ed evitare scambi di favori tra conoscenti, il sistema applica regole rigide:
Vincolo Economico: Il diritto di voto si sblocca solo a transazione o ingaggio realmente registrato sulla piattaforma.
Check-in Geoguidato: L'attivazione e la chiusura del servizio sul campo avvengono tramite scansione reciproca di un QR Code tra il dispositivo del lavoratore e quello del gestore, certificando la presenza fisica sul posto.
Ponderazione del Voto: L'algoritmo assegna un peso maggiore ai voti espressi dai gestori storici e dai locali partner, monitorando e segnalando scambi di voti ripetitivi o anomali tra gli stessi account.

*/
Login per i lavoratori, per i datori e voti a parte per le persone con qr code personale del lavoratore.
/*

1. Gestione Utenti e Autenticazione. La tabella principale gestisce l'accesso centralizzato. I ruoli determinano i privilegi e le dashboard.
User: id, email, password, ruolo (Lavoratore, Datore, Cliente), data_creazione.
2. Datori di Lavoro (Locali / Agenzie) Gestisce i profili di chi assume, inclusa la visibilità (partner commerciale o anonimo).
Datore: user_id (FK), compagnia, vat_number, indirizzo, anonimo (booleano), partner (Booleano), trust_scoreSe is_anonymous è true, il nome non appare negli annunci. is_partner sblocca la vetrina pubblicitaria. trust_score pesa i voti rilasciati.
3. Lavoratori e "Passaporto delle Stelle" Separa i dati anagrafici dalle singole "Schede Prestazione" (Profili Multi-Servizio).
Lavoratore: user_id (FK), nome, cognome, qr_code (String/UUID), stelle. Anagrafica base del lavoratore e il suo QR Code personale (usato per i voti diretti dei clienti).
Service_Cards: id, id_lavoratore (FK), tipo_lavoro (es. Maître, Cameriere), livello (Entry, Pro, Elite), tipo_prezzo (Orario, Prestazione, Budget), price_value, card_stars_avg, is_active. Permette allo stesso utente di essere "Entry" come barista e "Elite" come Wedding Planner, con tariffe e recensioni separate.
Card_Portfolios: id, service_card_id (FK), media_url, descrizione. Foto e video specifici per una singola scheda prestazione.
4. PPSV Match (Annunci e Incarichi)Gestisce la creazione degli annunci e l'algoritmo invertito (budget bloccato, invio ai profili in target).
Jobs: id, employer_id (FK), title, description, required_level (Entry/Pro/Elite), budget_locked, datetime_start, status. L'annuncio inserito dal locale con il budget già definito.
Job_Matches: id, job_id (FK), service_card_id (FK), match_score, status (Proposto, Accettato, Rifiutato)Le proposte inviate dall'algoritmo ai lavoratori compatibili per stelle, livello e tariffa.
5. Validazione Sul Campo (Antisofisticazione e Check-in) Traccia la prestazione reale tramite scansione incrociata, sbloccando i pagamenti e il diritto di voto.
Engagements: id, job_match_id (FK), check_in_time, check_in_lat, check_in_lon, check_out_time, status. Generato quando un Match è accettato. I campi check-in/out si popolano scansionando il QR del locale. Sblocca la recensione.
6. Sistema di Valutazione Meritocratica (Feedback e Clienti) Gestisce i voti sia dai datori di lavoro (post-ingaggio) sia dai clienti finali (tramite QR personale del lavoratore).
Reviews: id, reviewer_user_id (FK), service_card_id (FK), engagement_id (FK, Nullable), score (1-5), comment, review_type (Datore, Cliente), calculated_weight, created_at. engagement_id è obbligatorio per i datori di lavoro (vincolo economico). Se review_type è Cliente, il voto passa tramite scansione del personal_qr_code.
Fraud_Logs: id, reviewer_id, worker_id, flag_reason, created_at. Tabella di log per l'algoritmo antisofisticazione (es. segnala se lo stesso locale o cliente vota lo stesso lavoratore in modo anomalo e ripetitivo).
