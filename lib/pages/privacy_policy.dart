import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _navy = Color(0xFF0B1A3A);
const _gold = Color(0xFFFFB800);
const _grey = Color(0xFF6B7385);
const _bg = Color(0xFFEFF2F9);
const _border = Color(0xFF9AA0B5);
const _chip = Color(0xFFE3E6EE);

enum _Kind { p, sub, bullets, defs, table }

class _Block {
  final _Kind kind;
  final String text;
  final List<String> items;
  final List<(String, String)> pairs;
  const _Block._(this.kind, {this.text = '', this.items = const [], this.pairs = const []});
  const _Block.p(String text) : this._(_Kind.p, text: text);
  const _Block.sub(String text) : this._(_Kind.sub, text: text);
  const _Block.bullets(List<String> items) : this._(_Kind.bullets, items: items);
  const _Block.defs(List<(String, String)> pairs) : this._(_Kind.defs, pairs: pairs);
  const _Block.table(List<(String, String)> pairs) : this._(_Kind.table, pairs: pairs);
}

class _Section {
  final String title;
  final List<_Block> blocks;
  const _Section(this.title, this.blocks);
}

const _sections = <_Section>[
  _Section('1. Introduzione', [
    _Block.p("La presente Privacy Policy descrive le modalità con cui R8ed raccoglie, utilizza, conserva e protegge i dati personali degli utenti che utilizzano la piattaforma."),
    _Block.p("R8ed è una piattaforma digitale destinata al settore dell'ospitalità, della ristorazione, degli eventi e dei servizi correlati, che consente l'incontro tra lavoratori e datori di lavoro attraverso sistemi di matching, gestione delle disponibilità, organizzazione dei turni e comunicazione."),
    _Block.p("La piattaforma comprende inoltre un sistema di reputazione denominato Passaporto delle Stelle, attraverso il quale gli utenti possono ricevere valutazioni e recensioni."),
    _Block.p("Il trattamento dei dati personali avviene nel rispetto del Regolamento UE 2016/679 (GDPR), della normativa italiana applicabile e dei principi di liceità, correttezza, trasparenza, minimizzazione e limitazione della conservazione."),
  ]),
  _Section('2. Titolari del trattamento', [
    _Block.p("I titolari del trattamento sono i tre soci fondatori di R8ed, persone fisiche che determinano congiuntamente le finalità e i mezzi del trattamento dei dati personali."),
    _Block.p("I dati identificativi dei contitolari saranno inseriti prima della pubblicazione della presente informativa:"),
    _Block.bullets([
      "Contitolare 1: [NOME E COGNOME]",
      "Contitolare 2: [NOME E COGNOME]",
      "Contitolare 3: [NOME E COGNOME]",
    ]),
    _Block.p("La sede e gli ulteriori recapiti dei contitolari saranno comunicati prima dell'attivazione definitiva del servizio."),
    _Block.sub('Punto di contatto per la privacy'),
    _Block.p("Email: r8edapp@gmail.com"),
    _Block.p("I contitolari si impegnano a disciplinare le rispettive responsabilità mediante un accordo di contitolarità ai sensi dell'articolo 26 GDPR."),
    _Block.p("Gli utenti possono esercitare i propri diritti nei confronti di ciascun contitolare, indipendentemente dalla ripartizione interna delle responsabilità."),
    _Block.p("Il contenuto essenziale dell'accordo di contitolarità sarà reso disponibile agli interessati."),
  ]),
  _Section('3. Categorie di dati personali raccolti', [
    _Block.p("R8ed raccoglie esclusivamente i dati necessari al funzionamento dei servizi e alle finalità descritte nella presente informativa."),
    _Block.sub('3.1 Dati identificativi e di contatto'),
    _Block.p("Durante la registrazione possono essere raccolti:"),
    _Block.bullets([
      "Nome.",
      "Cognome.",
      "Indirizzo email.",
      "Numero di telefono.",
      "Data di nascita.",
      "Identificativo dell'account.",
    ]),
    _Block.sub('3.2 Dati relativi ai profili professionali'),
    _Block.p("Per gli account lavoratore possono essere raccolti:"),
    _Block.bullets([
      "Curriculum vitae, attraverso un collegamento a un servizio esterno.",
      "Competenze professionali.",
      "Esperienze lavorative.",
      "Informazioni contenute nella Service Card.",
      "Disponibilità lavorative.",
      "Recensioni e valutazioni ricevute.",
    ]),
    _Block.p("R8ed memorizza il collegamento al curriculum vitae e non necessariamente il documento originale."),
    _Block.p("L'accesso al curriculum dipende dalle impostazioni di condivisione del servizio esterno utilizzato dall'utente."),
    _Block.sub('3.3 Dati aziendali'),
    _Block.p("Per gli account datori di lavoro possono essere raccolti:"),
    _Block.bullets([
      "Nome dell'azienda.",
      "Partita IVA.",
      "Posizione geografica della sede.",
      "Informazioni relative all'attività.",
      "Recensioni ricevute.",
      "Informazioni relative alle opportunità lavorative pubblicate.",
    ]),
    _Block.p("Alcuni dati aziendali, tra cui nome, posizione della sede, Partita IVA e recensioni, possono essere visibili agli altri utenti."),
    _Block.sub("3.4 Dati relativi all'identificazione tramite NFC"),
    _Block.p("R8ed può utilizzare una funzionalità di lettura NFC della Carta d'Identità Elettronica per verificare l'identità dell'utente."),
    _Block.p("Durante questa procedura possono essere acquisiti:"),
    _Block.bullets([
      "Nome.",
      "Cognome.",
      "Data di nascita.",
    ]),
    _Block.p("I dati vengono utilizzati per la verifica dell'identità e non sono destinati alla conservazione permanente."),
    _Block.p("Al termine della verifica, i dati acquisiti attraverso la procedura NFC vengono eliminati, salvo eventuali informazioni strettamente necessarie a documentare l'esito della verifica, qualora ne sia individuata una valida base giuridica."),
    _Block.sub('3.5 Dati di localizzazione'),
    _Block.p("R8ed utilizza la funzionalità di geolocalizzazione del dispositivo attraverso la libreria Geolocator."),
    _Block.p("La posizione geografica viene acquisita durante l'utilizzo dell'applicazione per individuare e mostrare opportunità lavorative nelle vicinanze dell'utente."),
    _Block.p("La posizione viene utilizzata per effettuare la ricerca e non viene conservata come dato storico di localizzazione."),
    _Block.p("L'accesso alla posizione richiede le autorizzazioni previste dal sistema operativo del dispositivo."),
    _Block.sub('3.6 Dati relativi alle recensioni'),
    _Block.p("Quando un utente pubblica una recensione tramite QR code, R8ed può trattare:"),
    _Block.bullets([
      "Contenuto della recensione.",
      "Valutazione assegnata.",
      "Identità e nome del recensore.",
      "Profilo del soggetto recensito.",
      "Data della recensione.",
    ]),
    _Block.p("Il nome del recensore viene mostrato insieme alla recensione."),
    _Block.sub('3.7 Dati relativi alla chat'),
    _Block.p("R8ed mette a disposizione una chat interna tra gli utenti."),
    _Block.p("I messaggi sono progettati per utilizzare un sistema di crittografia end-to-end."),
    _Block.p("Il contenuto dei messaggi viene cifrato prima di essere trasmesso alla piattaforma, in modo che soltanto i partecipanti autorizzati alla conversazione possano leggerlo."),
    _Block.p("R8ed può trattare alcuni dati tecnici necessari al funzionamento della chat, quali identificativi delle conversazioni, destinatari, mittenti, orari e informazioni di consegna."),
    _Block.p("La disponibilità di tali metadati non comporta necessariamente la possibilità di leggere il contenuto dei messaggi."),
    _Block.sub('3.8 Dati tecnici'),
    _Block.p("Per consentire il funzionamento dell'applicazione possono essere trattati:"),
    _Block.bullets([
      "Identificativi Firebase.",
      "Token necessari alle notifiche push.",
      "Informazioni tecniche del dispositivo.",
      "Informazioni di autenticazione.",
      "Dati relativi alle richieste e alle operazioni effettuate nell'applicazione.",
    ]),
  ]),
  _Section('4. Finalità e basi giuridiche del trattamento', [
    _Block.p("I dati personali vengono trattati per le seguenti finalità."),
    _Block.table([
      ("Finalità", "Base giuridica prevista"),
      ("Registrazione e gestione account", "Art. 6(1)(b) GDPR"),
      ("Gestione dei profili", "Art. 6(1)(b) GDPR"),
      ("Matching lavorativo", "Art. 6(1)(b) GDPR"),
      ("Gestione delle candidature e dei turni", "Art. 6(1)(b) GDPR"),
      ("Comunicazioni tramite chat", "Art. 6(1)(b) GDPR"),
      ("Verifica dell'identità", "Art. 6(1)(f) GDPR, previa valutazione della necessità"),
      ("Gestione delle recensioni", "Art. 6(1)(b) e, ove applicabile, 6(1)(f) GDPR"),
      ("Geolocalizzazione per la ricerca", "Art. 6(1)(b) GDPR, nei limiti della richiesta dell'utente"),
      ("Sicurezza e prevenzione delle frodi", "Art. 6(1)(f) GDPR"),
      ("Adempimento degli obblighi normativi", "Art. 6(1)(c) GDPR"),
    ]),
    _Block.p("Le basi giuridiche definitive saranno verificate in relazione alle singole funzionalità prima della pubblicazione."),
    _Block.p("Quando il trattamento si basa sul legittimo interesse, R8ed effettua la valutazione del bilanciamento tra gli interessi perseguiti e i diritti e le libertà degli interessati."),
  ]),
  _Section('5. Matching e sistemi automatizzati', [
    _Block.p("R8ed utilizza un sistema di matching per suggerire ai datori di lavoro i lavoratori maggiormente compatibili con le opportunità pubblicate."),
    _Block.p("Il sistema considera principalmente:"),
    _Block.bullets([
      "Service Card attive.",
      "Distanza geografica rispetto all'opportunità.",
    ]),
    _Block.p("Il matching ha esclusivamente funzione di suggerimento."),
    _Block.p("La selezione finale del lavoratore viene effettuata manualmente dal datore di lavoro."),
    _Block.p("R8ed non adotta, sulla base delle informazioni attualmente previste, decisioni che determinano automaticamente l'assunzione o l'esclusione definitiva di un lavoratore."),
    _Block.p("Il sistema non sostituisce la valutazione del datore di lavoro e non garantisce l'effettiva instaurazione di un rapporto lavorativo."),
  ]),
  _Section('6. Visibilità e condivisione dei dati', [
    _Block.p("Alcune informazioni inserite dagli utenti possono essere rese visibili ad altri utenti della piattaforma."),
    _Block.p("In particolare:"),
    _Block.sub('Profili lavoratori'),
    _Block.bullets([
      "Nome e cognome.",
      "Curriculum e altri documenti professionali tramite collegamenti esterni, visibili agli utenti autenticati che consultano il profilo.",
      "Recensioni ricevute.",
      "Service Card.",
    ]),
    _Block.sub('Profili aziendali'),
    _Block.bullets([
      "Nome dell'azienda.",
      "Posizione della sede.",
      "Partita IVA.",
      "Documenti aziendali condivisi tramite collegamenti esterni.",
      "Recensioni ricevute.",
    ]),
    _Block.sub('Recensioni'),
    _Block.p("Il nome dell'autore viene mostrato pubblicamente insieme alla recensione."),
    _Block.p("L'utente è responsabile delle informazioni che decide di inserire nel proprio profilo e della loro correttezza."),
    _Block.p("R8ed non rende pubblici i contenuti delle conversazioni private."),
  ]),
  _Section('7. Servizi di terze parti e infrastruttura tecnologica', [
    _Block.p("Per il funzionamento dell'applicazione R8ed utilizza servizi tecnologici esterni."),
    _Block.p("Tra questi rientrano i servizi Firebase forniti da Google."),
    _Block.p("I servizi utilizzati comprendono:"),
    _Block.defs([
      ("Firebase Authentication", "gestione dell'autenticazione e degli account."),
      ("Cloud Firestore", "archiviazione dei dati."),
      ("Firebase Storage", "archiviazione dei file."),
      ("Firebase Cloud Messaging", "gestione delle notifiche push."),
      ("Firebase Cloud Functions", "esecuzione delle funzioni backend."),
    ]),
    _Block.p("Il database Cloud Firestore è configurato nella regione europea europe-west1 (Belgio)."),
    _Block.p("La scelta della regione europea è finalizzata a limitare la localizzazione dei dati del database all'infrastruttura europea selezionata."),
    _Block.p("La localizzazione del database non implica tuttavia che ogni servizio collegato, sistema di supporto o trattamento effettuato dal fornitore avvenga necessariamente nella stessa regione."),
    _Block.p("I fornitori esterni possono trattare dati personali in qualità di responsabili del trattamento o secondo il ruolo giuridico applicabile."),
    _Block.p("R8ed si impegna a utilizzare fornitori che offrano garanzie adeguate in materia di protezione dei dati personali e a disciplinare i relativi rapporti mediante gli accordi previsti dal GDPR."),
  ]),
  _Section('8. Trasferimento dei dati fuori dallo Spazio Economico Europeo', [
    _Block.p("Alcuni fornitori tecnologici potrebbero effettuare trattamenti o consentire accessi ai dati da Paesi situati al di fuori dello Spazio Economico Europeo."),
    _Block.p("In tali circostanze, il trasferimento avverrà esclusivamente nel rispetto delle condizioni previste dal GDPR, attraverso gli strumenti giuridici applicabili, quali decisioni di adeguatezza o clausole contrattuali standard, ove necessarie."),
    _Block.p("Gli utenti potranno richiedere informazioni sulle garanzie applicate scrivendo a r8edapp@gmail.com."),
  ]),
  _Section('9. Curriculum vitae e servizi esterni', [
    _Block.p("R8ed consente ai lavoratori di inserire un collegamento al proprio curriculum vitae."),
    _Block.p("Il collegamento al curriculum e agli altri documenti aggiunti è mostrato agli utenti autenticati che consultano il profilo. L'utente deve aggiungere solo documenti che desidera condividere con tali utenti."),
    _Block.p("Il documento originale può essere ospitato su piattaforme esterne, quali servizi di archiviazione o reti professionali."),
    _Block.p("R8ed memorizza il collegamento fornito dall'utente e non assume il controllo dei trattamenti effettuati dai fornitori esterni."),
    _Block.p("L'utente deve verificare le impostazioni di accesso applicate dal servizio esterno: i collegamenti configurati come accessibili a chiunque potrebbero consentire l'apertura del documento anche al di fuori della piattaforma."),
    _Block.p("I fornitori esterni applicano le proprie informative privacy e condizioni di utilizzo."),
  ]),
  _Section('10. Crittografia e sicurezza delle comunicazioni', [
    _Block.p("R8ed utilizza un sistema di crittografia end-to-end per proteggere il contenuto delle conversazioni tra utenti."),
    _Block.p("La cifratura viene effettuata prima che i messaggi raggiungano l'infrastruttura della piattaforma."),
    _Block.p("R8ed non dovrebbe essere in grado di leggere il contenuto dei messaggi cifrati, purché l'implementazione tecnica e la gestione delle chiavi rispettino effettivamente tale architettura."),
    _Block.p("La piattaforma adotta inoltre misure tecniche e organizzative volte a proteggere i dati personali contro accessi non autorizzati, perdita, alterazione o divulgazione indebita."),
    _Block.p("Nessun sistema informatico può garantire una sicurezza assoluta."),
  ]),
  _Section('11. Conservazione dei dati', [
    _Block.p("R8ed applica il principio di limitazione della conservazione previsto dal GDPR."),
    _Block.p("I dati personali vengono conservati per il periodo necessario al perseguimento delle finalità per cui sono stati raccolti."),
    _Block.p("In particolare:"),
    _Block.bullets([
      "I dati del profilo vengono conservati per la durata dell'account.",
      "I dati del curriculum vengono eliminati insieme al relativo collegamento.",
      "I dati acquisiti attraverso NFC vengono eliminati al termine della verifica, secondo le modalità effettivamente implementate.",
      "I dati di localizzazione non vengono conservati come storico delle posizioni.",
      "Le recensioni vengono conservate finché permane il relativo profilo e non interviene una richiesta di cancellazione o un'altra causa legittima di eliminazione.",
      "I messaggi vengono conservati secondo le funzionalità della chat e le regole di cancellazione.",
      "I dati tecnici vengono conservati per il tempo strettamente necessario alle finalità operative e di sicurezza.",
    ]),
    _Block.p("Gli eventuali termini specifici di conservazione dei log e delle copie di sicurezza saranno definiti e documentati prima della pubblicazione."),
  ]),
  _Section('12. Cancellazione dell\'account e dei dati personali', [
    _Block.p("L'utente può richiedere la cancellazione definitiva del proprio account."),
    _Block.p("La cancellazione comporta l'eliminazione dei dati personali associati all'account, secondo quanto previsto dalla normativa applicabile."),
    _Block.p("In particolare, la procedura prevede:"),
    _Block.bullets([
      "Eliminazione del profilo personale.",
      "Eliminazione delle informazioni professionali.",
      "Eliminazione dei collegamenti ai curriculum.",
      "Eliminazione delle recensioni pubblicate dall'utente.",
      "Eliminazione dei messaggi associati all'utente, secondo l'architettura della chat.",
      "Eliminazione degli ulteriori dati personali non più necessari.",
    ]),
    _Block.p("La richiesta viene avviata senza ingiustificato ritardo."),
    _Block.p("La cancellazione può essere limitata esclusivamente nei casi in cui la conservazione di determinati dati sia necessaria per adempiere obblighi di legge o per accertare, esercitare o difendere un diritto in sede giudiziaria."),
    _Block.p("Le copie di sicurezza saranno gestite attraverso procedure tecniche di eliminazione o sovrascrittura, con accesso limitato fino alla loro eliminazione definitiva."),
    _Block.p("La cancellazione non comporta la possibilità di eliminare dati che riguardano altri utenti e che debbano essere conservati per una valida ragione giuridica."),
  ]),
  _Section('13. Diritti degli interessati', [
    _Block.p("Gli utenti possono esercitare i diritti previsti dagli articoli 15-22 del GDPR, nei limiti e alle condizioni stabilite dalla normativa."),
    _Block.p("In particolare possono richiedere:"),
    _Block.bullets([
      "Accesso ai propri dati personali.",
      "Rettifica dei dati inesatti.",
      "Cancellazione dei dati.",
      "Limitazione del trattamento.",
      "Portabilità dei dati, quando applicabile.",
      "Opposizione al trattamento, quando applicabile.",
      "Revoca del consenso, qualora il trattamento si basi sul consenso.",
    ]),
    _Block.p("Le richieste possono essere inviate all'indirizzo:"),
    _Block.sub('r8edapp@gmail.com'),
    _Block.p("I contitolari risponderanno nei termini previsti dal GDPR, normalmente entro un mese dal ricevimento della richiesta, salvo proroghe nei casi consentiti."),
    _Block.p("L'esercizio dei diritti è gratuito, salvo le eccezioni previste dalla legge."),
  ]),
  _Section('14. Reclami al Garante per la Protezione dei Dati Personali', [
    _Block.p("Qualora l'utente ritenga che il trattamento dei propri dati personali violi la normativa applicabile, può presentare un reclamo al Garante per la Protezione dei Dati Personali."),
    _Block.p("Sito ufficiale: https://www.garanteprivacy.it/"),
    _Block.p("Il diritto di presentare reclamo non preclude la possibilità di esercitare ulteriori diritti previsti dalla legge."),
  ]),
  _Section('15. Trattamento dei dati dei minori', [
    _Block.p("La registrazione e l'utilizzo degli account R8ed sono riservati esclusivamente a persone che abbiano compiuto 18 anni."),
    _Block.p("R8ed non intende offrire i propri servizi a minori."),
  ]),
  _Section('16. Modifiche alla Privacy Policy', [
    _Block.p("R8ed può aggiornare la presente Privacy Policy per adeguarla a modifiche normative, tecniche o organizzative."),
    _Block.p("Le modifiche sostanziali saranno comunicate agli utenti attraverso notifiche all'interno dell'applicazione o altri canali disponibili."),
    _Block.p("La versione aggiornata sarà resa disponibile nell'applicazione e recherà la relativa data di aggiornamento."),
  ]),
  _Section('17. Contatti', [
    _Block.p("Per qualsiasi richiesta relativa alla protezione dei dati personali, è possibile contattare i contitolari del trattamento tramite:"),
    _Block.defs([
      ("Email", "r8edapp@gmail.com"),
      ("Piattaforma", "R8ed"),
      ("Territorio operativo", "Italia"),
    ]),
  ]),
];

Widget _topBar(BuildContext context, String title) {
  return Container(
    width: double.infinity,
    color: _navy,
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
    child: SafeArea(
      bottom: false,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 28),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    ),
  );
}

Widget _card({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border, width: 1.2),
      boxShadow: const [
        BoxShadow(color: Color(0x140B1A3A), blurRadius: 16, offset: Offset(0, 4)),
      ],
    ),
    child: child,
  );
}

class PrivacyPolicy extends StatelessWidget {
  const PrivacyPolicy({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _topBar(context, 'Privacy'),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
                  children: [
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Privacy Policy', style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.w800, color: _navy)),
                          const SizedBox(height: 4),
                          Text('R8ed – Informativa sul trattamento dei dati personali', style: GoogleFonts.montserrat(fontSize: 15, fontWeight: FontWeight.w600, color: _navy)),
                          const SizedBox(height: 10),
                          Text('Ultimo aggiornamento: 21 novembre 2026', style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
                          Text('Versione: 1.0', style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
                          Text('Territorio di riferimento: Italia e Unione Europea', style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final s in _sections) ...[
                      _buildSection(s),
                      const SizedBox(height: 18),
                    ],
                    Center(
                      child: Text("Fine dell'informativa.", style: GoogleFonts.montserrat(fontSize: 13, fontWeight: FontWeight.w700, color: _grey)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(_Section s) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.title, style: GoogleFonts.montserrat(fontSize: 19, fontWeight: FontWeight.w800, color: _navy)),
          const SizedBox(height: 12),
          ...s.blocks.map(_buildBlock),
        ],
      ),
    );
  }

  TextStyle get _body => GoogleFonts.montserrat(fontSize: 14, height: 1.55, color: _grey);

  Widget _bullet() => Padding(
    padding: const EdgeInsets.only(top: 8, right: 10),
    child: Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle),
    ),
  );

  Widget _buildBlock(_Block b) {
    switch (b.kind) {
      case _Kind.p:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(b.text, style: _body),
        );
      case _Kind.sub:
        return Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(b.text, style: GoogleFonts.montserrat(fontSize: 15, fontWeight: FontWeight.w800, color: _navy)),
        );
      case _Kind.bullets:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              for (final item in b.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_bullet(), Expanded(child: Text(item, style: _body))],
                  ),
                ),
            ],
          ),
        );
      case _Kind.defs:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              for (final d in b.pairs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bullet(),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: _body,
                            children: [
                              TextSpan(text: '${d.$1}: ', style: _body.copyWith(fontWeight: FontWeight.w800, color: _navy)),
                              TextSpan(text: d.$2),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      case _Kind.table:
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Table(
              border: TableBorder.all(color: _border),
              columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1)},
              children: [
                for (var i = 0; i < b.pairs.length; i++)
                  TableRow(
                    decoration: BoxDecoration(color: i == 0 ? _chip : Colors.white),
                    children: [
                      _cell(b.pairs[i].$1, i == 0),
                      _cell(b.pairs[i].$2, i == 0),
                    ],
                  ),
              ],
            ),
          ),
        );
    }
  }

  Widget _cell(String text, bool header) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Text(
        text,
        style: header
            ? _body.copyWith(fontWeight: FontWeight.w800, color: _navy)
            : _body.copyWith(height: 1.4),
      ),
    );
  }
}
