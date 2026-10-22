# SPECIFICHE TECNICHE E FUNZIONALI
**Progetto:** Mise - People Personal Stars Valuation (PPSV)
**Slogan:** Lo standard dell'eccellenza, dove il talento incontra il prestigio.
**Modello di Business:** Piattaforma B2B/B2C di matching e certificazione meritocratica per il settore della ristorazione, degli eventi e dell'accoglienza.

## 1. Executive Summary e Visione del Progetto
Mise - PPSV è progettato per scardinare e superare definitivamente il tradizionale curriculum cartaceo, trasformandolo in un "Passaporto delle Stelle" 100% digitale, dinamico e verificabile in tempo reale. 
L'obiettivo strategico è duplice:
*   **Per i lavoratori:** Costruire una reputazione professionale portabile e inattaccabile, basata esclusivamente sul merito e sulle prestazioni validate sul campo.
*   **Per i datori di lavoro (Locali, Agenzie, Hotel):** Fornire un accesso immediato all'eccellenza operativa, abbattendo i tempi burocratici di recruiting e offrendo al contempo una vetrina pubblicitaria di prestigio per il proprio brand.

La piattaforma è inclusiva ma intrinsecamente meritocratica, accogliendo tutte le figure dell'hospitality, da chi muove i primi passi fino ai professionisti della regia di eventi esclusivi.

## 2. Architettura delle Carriere (Inclusività dal Basso verso l'Alto)
Per garantire la scalabilità e far coesistere figure professionali diverse senza diluire il posizionamento di fascia alta del brand, l'ecosistema è segmentato in tre livelli operativi:

*   **Livello Entry:**
    *   *Target:* Aiuto camerieri, runner, baristi junior, studenti o lavoratori occasionali.
    *   *Modello Economico:* Tariffe base o giornaliere (es. 50€ - 70€ a prestazione).
    *   *Scopo:* Permettere di fare esperienza sul campo, arrotondare e accumulare le prime recensioni certificate per innescare l'up-skilling.
*   **Livello Pro:**
    *   *Target:* Camerieri esperti, chef de rang, barman professionisti, hostess d'accoglienza con standing elevato.
    *   *Modello Economico:* Tariffe di mercato professionali, calcolate su base oraria o a singolo servizio.
    *   *Scopo:* Consolidare una solida reputazione digitale e ottenere accesso ai locali e alle strutture più prestigiose della città.
*   **Livello Elite / Master:**
    *   *Target:* Wedding Planner, Event Director, Maître d'hotel, Sommelier certificati, Chef a domicilio.
    *   *Modello Economico:* Tariffe ad alto budget basate sulla complessità progettuale e organizzativa dell'evento (es. 2.500€ - 5.000€ a evento).
    *   *Scopo:* Gestire la regia di prestazioni incisive, operando in contesti esclusivi e ad alta marginalità.

## 3. Funzionalità Core e Modello Operativo
L'infrastruttura dell'app ruota attorno a tre pilastri funzionali:

*   **Profili Multi-Servizio (Service Cards):**
    Un singolo utente (Lavoratore) può attivare molteplici "Schede Prestazione" all'interno del medesimo account. Ciò significa che un professionista può proporsi come livello *Elite* per la mansione di Wedding Planner (con tariffa a budget) e, parallelamente, come livello *Pro* per la mansione di Cameriere (con tariffa a prestazione). Ogni scheda ha recensioni, tariffe, foto e video (Card Portfolios) rigorosamente isolati e specifici per quel ruolo.
*   **Vetrina Pubblicitaria e Privacy per i Datori di Lavoro:**
    Chi ingaggia ha il totale controllo della propria esposizione. Un locale può decidere di operare in completo anonimato per tutelare la privacy aziendale, oppure qualificarsi come "Partner Commerciale". In questo caso, il marchio del locale viene associato pubblicamente ai lavoratori a 5 stelle del suo staff, trasformando il costo del personale in una potente leva di marketing e certificando l'eccellenza del servizio di fronte ai commensali.
*   **PPSV Match (L'Algoritmo Invertito):**
    Per eliminare la logica deleteria delle aste al ribasso, i datori di lavoro inseriscono annunci di ricerca (*Jobs*) con un budget fisso e bloccato (es. "Cerco Wedding Planner, budget 3.500€"). L'algoritmo incrocia la richiesta e la propone esclusivamente ai profili che risultano pienamente in target per numero di stelle, livello di competenza e range tariffario compatibile.

## 4. Ecosistema di Sicurezza e Validazione Antisofisticazione
Per garantire che il "Passaporto delle Stelle" sia inattaccabile e privo di recensioni false o di scambio di favori, PPSV implementa rigidi protocolli di validazione:

*   **Vincolo Economico:** Il diritto di voto da parte di un datore di lavoro si sblocca unicamente a fronte di una transazione economica o di un ingaggio effettivamente registrato e concluso sulla piattaforma.
*   **Check-in Geoguidato:** L'attivazione e la chiusura della prestazione avvengono sul campo. Il lavoratore e il gestore devono scansionare reciprocamente un QR Code dai rispettivi dispositivi. Questo processo certifica orari, data e la reale presenza fisica sul posto tramite coordinate GPS (Lat/Lon).
*   **Ponderazione del Voto:** L'algoritmo non valuta tutte le recensioni allo stesso modo. Assegna un peso maggiore (*calculated_weight*) ai voti espressi da datori di lavoro storici con alto "trust score" e segnala automaticamente eventuali pattern sospetti (es. voti ripetitivi tra gli stessi account) isolandoli in un registro dedicato (*Fraud_Logs*).
*   **Scansione Diretta B2C:** Il sistema prevede recensioni anche da parte dei clienti finali (i commensali). Essi possono valutare la performance del lavoratore scansionando il suo QR Code personale (slegato dall'ingaggio del locale), garantendo un flusso di feedback differenziato tra il B2B e il B2C.

## 5. Schema Strutturale del Database
Il modello dati è progettato per garantire la separazione dei ruoli, la tracciabilità delle transazioni e la scalabilità dell'algoritmo di match.

### A. Gestione Utenti e Accessi
*   **User:** `id`, `email`, `password_hash`, `ruolo` (Lavoratore, Datore, Cliente), `data_creazione`. (Accesso centralizzato).
*   **Datore:** `id`, `user_id` (FK), `compagnia`, `vat_number`, `indirizzo`, `anonimo` (Boolean), `partner` (Boolean), `trust_score`. Regola l'esposizione commerciale (anonimo vs partner) e la validità del peso del voto.
*   **Lavoratore:** `id`, `user_id` (FK), `nome`, `cognome`, `qr_code` (String/UUID personale per voti diretti dei clienti), `stelle` (Media globale).

### B. Gestione Servizi e Portfolio
*   **Service_Cards:** `id`, `id_lavoratore` (FK), `tipo_lavoro` (es. Maître, Cameriere), `livello` (Entry, Pro, Elite), `tipo_prezzo` (Orario, Prestazione, Budget), `price_value`, `card_stars_avg`, `is_active`.
*   **Card_Portfolios:** `id`, `service_card_id` (FK), `media_url`, `descrizione`. (Contenuti multimediali specifici per la singola scheda prestazione).

### C. Matching e Ingaggi (PPSV Match)
*   **Jobs:** `id`, `employer_id` (FK), `title`, `description`, `required_level`, `budget_locked`, `datetime_start`, `status`. (La richiesta di ingaggio con budget già stanziato e non negoziabile al ribasso).
*   **Job_Matches:** `id`, `job_id` (FK), `service_card_id` (FK), `match_score`, `status` (Proposto, Accettato, Rifiutato). (Le combinazioni ottimali generate dall'algoritmo).
*   **Engagements:** `id`, `job_match_id` (FK), `check_in_time`, `check_in_lat`, `check_in_lon`, `check_out_time`, `status`. (Tracciato effettivo della prestazione lavorativa sul campo).

### D. Valutazioni e Integrità
*   **Reviews:** `id`, `reviewer_user_id` (FK), `service_card_id` (FK), `engagement_id` (FK, Nullable), `score` (1-5), `comment`, `review_type` (Datore, Cliente), `calculated_weight`, `created_at`. (L'`engagement_id` è obbligatorio per i voti dei Datori per rispettare il Vincolo Economico).
*   **Fraud_Logs:** `id`, `reviewer_id` (FK), `worker_id` (FK), `flag_reason`, `created_at`. (Registro dedicato alla cyber-security e al sistema antisofisticazione per tracciare comportamenti anomali).
