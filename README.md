# R8ed — Il lavoro a chiamata basato sulla reputazione verificata

> **Perché "R8ed"?** Il nome nasce da un gioco di parole con l'inglese **"Rated"** (*valutato / recensito*, pronunciato *R-eight-ed*): riflette l'essenza stessa della piattaforma, dove ogni prestazione lavorativa si traduce in una valutazione reale, verificata sul campo e portabile nel tempo.

**R8ed** è una piattaforma mobile multipiattaforma progettata per connettere in tempo reale **lavoratori disponibili per incarichi a chiamata / giornalieri** con **datori di lavoro** che hanno necessità operative immediate, introducendo un sistema unico di **reputazione verificata sul campo tramite QR Code**.

---

## 🎯 Visione e Proposta di Valore (Per Investitori e Partner)

### Il Problema
Nel settore dei lavori a chiamata, della ristorazione, degli eventi, della logistica e dei servizi su turni giornalieri esistono tre criticità principali:
1. **Tempi di ingaggio lenti:** trovare personale affidabile all'ultimo minuto richiede telefonate, agenzie costose o passaparola poco scalabili.
2. **Asimmetria informativa:** i datori di lavoro faticano a valutare l'affidabilità reale di un candidato per un turno singolo; allo stesso modo, i lavoratori onesti non hanno modo di "portare con sé" una reputazione certificata tra un'azienda e l'altra.
3. **Recensioni scollegate dalla realtà:** sulle piattaforme tradizionali le valutazioni sono spesso generiche, anonime o non legate a una prestazione reale osservata dal vivo.

### La Soluzione R8ed
R8ed trasforma ogni giornata lavorativa in un asset reputazionale misurabile attraverso un ecosistema a **tre attori**:

* 👷 **Worker (Lavoratore):** crea il proprio profilo professionale e le proprie *Service Card* (competenze e disponibilità), esplora gli incarichi disponibili nelle vicinanze, si candida per lavori giornalieri o a chiamata e costruisce il proprio **Passaporto della Reputazione (Trust Score)**.
* 🏢 **Employer (Datore di Lavoro):** pubblica offerte di lavoro a chiamata con dettagli operativi e posizione geografica, valuta i candidati, gestisce gli ingaggi (*Engagements*) e comunica direttamente con i lavoratori selezionati.
* 📱 **Client (Cliente / Osservatore sul campo):** è l'utente finale o l'osservatore diretto che vede all'opera il Worker (o l'Employer) durante il servizio. Scansionando il **QR Code univoco** presente sul profilo dell'utente, può lasciare una **recensione ad personam** legata all'esperienza reale appena vissuta.

### Punti di Forza del Modello
* **Reputazione Portabile e Anti-Frode:** ogni profilo dispone di un QR Code personale per raccogliere feedback diretti sul campo, alimentando un algoritmo proprietario di **Trust Score** calcolato lato server.
* **Geolocalizzazione e Rapidità:** incrocio rapido tra domanda e offerta su base geografica per coprire turni giornalieri e urgenze operative.
* **Ecosistema Completo:** chat integrata tra Employer e Worker, notifiche push in tempo reale, sistema di segnalazione abusi e gestione granulare dei consensi privacy.

---

## 🛠️ Architettura e Stack Tecnologico (Per Sviluppatori)

Il progetto è sviluppato con **Flutter** per il client multipiattaforma e **Firebase** per l'infrastruttura serverless, l'autenticazione, il database e il calcolo della reputazione.

### Tecnologie Principali
* **Frontend:** Flutter & Dart (target mobile **Android** e **iOS**, con supporto configurato anche per Web e Desktop)
* **Backend & Database:** Firebase Authentication, Cloud Firestore, Firebase Cloud Functions (Node.js)
* **Servizi di Localizzazione:** Google Maps & Geolocator
* **Notifiche:** Firebase Cloud Messaging (FCM)
* **Sicurezza:** Firestore Security Rules (`firestore.rules`), crittografia applicativa (`crypto_service.dart`) e gestione consensi GDPR (`consent_service.dart`)
* **CI/CD:** GitHub Actions per build e release automatizzate su Android e iOS

---

## 📂 Struttura del Repository

### Migrazione dei profili privati

Prima di distribuire le nuove regole Firestore, migra i profili già presenti con le credenziali Firebase Admin configurate. Puoi prima controllare quanti documenti saranno elaborati:

```bash
cd functions
npm run migrate:private-profiles -- --dry-run
```

Poi esegui la migrazione:

```bash
npm run migrate:private-profiles
```

La migrazione sposta i dati personali in documenti leggibili solo dal proprietario e prepara i dati pubblici dei profili. Eseguila prima del deploy delle regole, così le schermate dei profili possono continuare a leggere i documenti pubblici già aggiornati.

### Riepiloghi per dashboard, recensioni e notifiche

Le dashboard, i profili e il Trust Score leggono documenti di riepilogo aggiornati dalle Cloud Functions. Il ricalcolo del Trust Score usa riepiloghi delle recensioni ponderate e degli ingaggi completati o annullati, senza rileggere ogni volta lo storico completo. Prima di distribuire la nuova versione dell'app, pubblica funzioni, regole e indici:

Completa prima la migrazione dei profili privati descritta sopra, se non l'hai già eseguita.

```bash
firebase deploy --only functions,firestore:rules,firestore:indexes
```

Poi, dalla cartella `functions`, controlla la ricostruzione dei riepiloghi senza scrivere dati:

```bash
npm run rebuild:summary-stats
```

Quando il riepilogo è corretto, inizializza i contatori e le statistiche esistenti:

```bash
npm run rebuild:summary-stats -- --apply
```

Esegui l'inizializzazione dopo il deploy delle nuove funzioni e prima di distribuire la nuova versione mobile. Durante la ricostruzione evita modifiche a lavori, candidature, recensioni, ingaggi e notifiche: il programma sostituisce i riepiloghi interni con i dati letti in quel momento. Ricostruisce `dashboard_stats`, `review_stats`, `engagement_stats`, `notification_stats` e `summary_stat_sources`, poi ricalcola il Trust Score dei datori di lavoro. Se hai indici Firestore creati manualmente, aggiungili a `firestore.indexes.json` prima di pubblicarli.

```text
R8ed/
├── .github/workflows/          # Pipeline CI/CD (android-release.yml, ios-release.yml, release-all.yml)
├── android/                    # Configurazione nativa Android (com.r8ed.app)
├── ios/                        # Configurazione nativa iOS
├── functions/                  # Firebase Cloud Functions (Node.js)
│   ├── index.js                # Trigger ed endpoint serverless
│   └── trust_score.js          # Motore di calcolo del Trust Score e reputazione
├── lib/
│   ├── app_router/             # Gestione della navigazione e delle rotte (app_router.dart)
│   ├── pages/
│   │   ├── client/             # Registrazione e flussi dedicati al ruolo Client
│   │   ├── employer/           # Dashboard, creazione lavori, candidati, ingaggi, chat e profilo aziendale/personale
│   │   ├── worker/             # Home, lavori disponibili, service cards, candidati, notifiche e profilo
│   │   └── *.dart              # Login, Welcome, Reset Password, Profile Viewer, Recensioni, Privacy & Termini
│   ├── services/               # Logica di business (job_service, user_service, crypto_service, consent_service)
│   ├── widgets/                # Componenti riutilizzabili (my_qr_code_page, passport_hero, push_service, report_button)
│   ├── firebase_options.dart   # Configurazione multipiattaforma Firebase
│   └── main.dart                # Entry point dell'applicazione
├── firestore.rules             # Regole di sicurezza e permessi di lettura/scrittura su Firestore
├── firebase.json               # Configurazione deploy Firebase (Firestore & Functions)
├── dart_defines.json           # Variabili d'ambiente a compile-time
└── pubspec.yaml                # Dipendenze e asset del progetto Flutter
