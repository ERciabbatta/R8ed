import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const _navy = Color(0xFF0B1A3A);
const _gold = Color(0xFFFFB800);
const _grey = Color(0xFF6B7385);
const _bg = Color(0xFFEFF2F9);
const _border = Color(0xFF9AA0B5);

enum _Kind { p, sub, bullets, numbered, defs }

class _Block {
  final _Kind kind;
  final String text;
  final List<String> items;
  final List<(String, String)> defs;
  const _Block._(this.kind, {this.text = '', this.items = const [], this.defs = const []});
  const _Block.p(String text) : this._(_Kind.p, text: text);
  const _Block.sub(String text) : this._(_Kind.sub, text: text);
  const _Block.bullets(List<String> items) : this._(_Kind.bullets, items: items);
  const _Block.numbered(List<String> items) : this._(_Kind.numbered, items: items);
  const _Block.defs(List<(String, String)> defs) : this._(_Kind.defs, defs: defs);
}

class _Section {
  final String title;
  final List<_Block> blocks;
  const _Section(this.title, this.blocks);
}

const _sections = <_Section>[
  _Section('1. Premesse e identificazione del gestore', [
    _Block.p("I presenti Termini e Condizioni disciplinano l'accesso e l'utilizzo di R8ed, piattaforma digitale destinata al settore dell'ospitalità, della ristorazione, degli eventi e dei servizi correlati."),
    _Block.p("R8ed è un progetto sviluppato da tre soci, tutti maggiorenni, con sede operativa prevista in Italia."),
    _Block.p("Il soggetto giuridico responsabile della gestione della piattaforma sarà:"),
    _Block.bullets([
      "Denominazione: [DA DEFINIRE]",
      "Forma giuridica: [DA DEFINIRE]",
      "Sede legale: [DA DEFINIRE]",
      "Codice fiscale e Partita IVA: [DA DEFINIRE]",
      "Indirizzo e-mail: [DA DEFINIRE]",
      "Indirizzo PEC: [DA DEFINIRE]",
    ]),
    _Block.p("Fino alla costituzione e all'identificazione del soggetto giuridico responsabile, i presenti Termini costituiscono una bozza e non devono essere pubblicati come condizioni contrattuali definitive."),
  ]),
  _Section('2. Definizioni', [
    _Block.p("Ai fini dei presenti Termini si intende per:"),
    _Block.defs([
      ("R8ed", "la piattaforma digitale, l'applicazione e i relativi servizi."),
      ("Gestore", "il soggetto giuridico responsabile della gestione di R8ed."),
      ("Utente", "qualsiasi persona che utilizzi la piattaforma."),
      ("Lavoratore", "utente che mette a disposizione le proprie competenze professionali e disponibilità."),
      ("Datore di lavoro", "utente che rappresenta un'impresa o un'attività e pubblica opportunità lavorative."),
      ("Cliente", "utente che utilizza la piattaforma per consultare e lasciare valutazioni tramite QR code."),
      ("Matching", "sistema di abbinamento tra opportunità lavorative e profili professionali."),
      ("Passaporto delle Stelle", "sistema di reputazione e valutazione degli utenti."),
      ("QR code", "codice identificativo utilizzato per accedere alla funzione di recensione di un determinato profilo."),
    ]),
  ]),
  _Section('3. Oggetto del servizio', [
    _Block.p("R8ed è una piattaforma digitale che facilita l'incontro tra domanda e offerta di opportunità professionali nel settore dell'ospitalità e degli eventi."),
    _Block.p("La piattaforma mette a disposizione funzionalità quali:"),
    _Block.bullets([
      "Creazione e gestione di profili professionali.",
      "Pubblicazione di opportunità lavorative.",
      "Consultazione delle candidature.",
      "Matching tra lavoratori e opportunità.",
      "Suggerimenti automatici basati sulla compatibilità dei profili.",
      "Gestione delle disponibilità.",
      "Organizzazione e gestione dei turni.",
      "Prenotazione e conferma delle disponibilità.",
      "Comunicazione tramite chat interna.",
      "Sistema di recensioni e reputazione.",
      "Localizzazione delle opportunità in prossimità dell'utente.",
    ]),
    _Block.p("R8ed non gestisce direttamente i pagamenti tra lavoratori e datori di lavoro. Eventuali compensi relativi alle prestazioni professionali vengono concordati e corrisposti al di fuori della piattaforma."),
  ]),
  _Section('4. Registrazione e requisiti di accesso', [
    _Block.p("L'utilizzo delle funzionalità riservate di R8ed richiede la creazione di un account personale."),
    _Block.p("La registrazione è consentita esclusivamente a persone che abbiano compiuto il diciottesimo anno di età."),
    _Block.p("Durante la registrazione potranno essere richiesti:"),
    _Block.bullets([
      "Nome e cognome.",
      "Numero di telefono.",
      "Informazioni necessarie alla creazione del profilo.",
      "Informazioni relative alla posizione geografica, previo consenso o autorizzazione richiesta dal dispositivo.",
      "Ulteriori informazioni eventualmente necessarie per le funzionalità specifiche dell'account.",
    ]),
    _Block.p("Per gli account aziendali potranno essere richiesti dati identificativi dell'impresa, compresa la Partita IVA."),
    _Block.p("L'eventuale richiesta di documenti d'identità e le procedure di verifica dell'identità e della Partita IVA saranno disciplinate da procedure specifiche e dalla relativa informativa privacy."),
    _Block.p("L'utente si impegna a fornire informazioni veritiere, aggiornate e complete."),
    _Block.p("È vietato creare account utilizzando identità false, informazioni ingannevoli o dati appartenenti a terzi senza autorizzazione."),
  ]),
  _Section('5. Tipologie di account', [
    _Block.sub('5.1 Account Lavoratore'),
    _Block.p("Il lavoratore può:"),
    _Block.bullets([
      "Creare e aggiornare il proprio profilo professionale.",
      "Inserire competenze, esperienze e qualifiche.",
      "Indicare le proprie disponibilità.",
      "Visualizzare opportunità lavorative.",
      "Ricevere suggerimenti di matching.",
      "Candidarsi alle opportunità pubblicate.",
      "Comunicare con i datori di lavoro attraverso la chat.",
      "Consultare il proprio Passaporto delle Stelle.",
      "Ricevere recensioni e valutazioni.",
    ]),
    _Block.p("Il lavoratore è responsabile della correttezza delle informazioni inserite nel proprio profilo."),
    _Block.sub('5.2 Account Datore di lavoro'),
    _Block.p("Il datore di lavoro può:"),
    _Block.bullets([
      "Creare e gestire un profilo aziendale.",
      "Pubblicare opportunità lavorative.",
      "Definire requisiti e competenze richieste.",
      "Consultare i profili dei lavoratori.",
      "Ricevere candidature.",
      "Visualizzare i suggerimenti di matching.",
      "Gestire disponibilità e turni.",
      "Selezionare e confermare manualmente i lavoratori.",
      "Comunicare con i lavoratori.",
      "Ricevere recensioni e valutazioni.",
    ]),
    _Block.p("Il datore di lavoro è responsabile della correttezza delle opportunità pubblicate e delle informazioni relative alla propria attività."),
    _Block.p("La pubblicazione di un'opportunità non costituisce automaticamente un'offerta di lavoro vincolante né determina l'instaurazione di un rapporto lavorativo."),
    _Block.sub('5.3 Account Cliente'),
    _Block.p("Il cliente può utilizzare R8ed per consultare le informazioni rese disponibili dalla piattaforma e lasciare recensioni attraverso gli appositi QR code."),
    _Block.p("Il cliente non può prenotare direttamente i lavoratori, selezionarli per un turno o instaurare attraverso il proprio account un rapporto lavorativo."),
    _Block.p("Le recensioni possono riguardare lavoratori, datori di lavoro e aziende presenti sulla piattaforma."),
  ]),
  _Section('6. Matching e gestione delle opportunità', [
    _Block.p("R8ed mette a disposizione sistemi di matching che possono operare attraverso:"),
    _Block.numbered([
      "Candidature spontanee dei lavoratori.",
      "Suggerimenti automatici di profili compatibili con le opportunità pubblicate.",
    ]),
    _Block.p("I suggerimenti possono essere elaborati sulla base delle informazioni professionali disponibili, delle competenze, delle disponibilità e della compatibilità con i requisiti indicati dal datore di lavoro."),
    _Block.p("Il matching rappresenta uno strumento di supporto e non costituisce una garanzia di selezione, assunzione o svolgimento della prestazione."),
    _Block.p("La decisione finale relativa alla selezione del lavoratore spetta al datore di lavoro."),
    _Block.p("La conferma di un turno deve essere effettuata manualmente dal datore di lavoro."),
    _Block.p("La piattaforma può consentire la gestione delle disponibilità, delle candidature e delle conferme, senza sostituirsi agli accordi contrattuali tra le parti."),
  ]),
  _Section('7. Rapporti tra lavoratori e datori di lavoro', [
    _Block.p("R8ed facilita il contatto tra lavoratori e datori di lavoro."),
    _Block.p("L'eventuale rapporto professionale o lavorativo viene instaurato direttamente tra le parti e al di fuori della piattaforma."),
    _Block.p("Le parti sono responsabili di:"),
    _Block.bullets([
      "Definire la natura del rapporto.",
      "Concordare condizioni economiche e modalità di pagamento.",
      "Predisporre gli eventuali contratti.",
      "Rispettare la normativa lavoristica, fiscale e previdenziale applicabile.",
      "Adempiere agli obblighi relativi alla salute e sicurezza sul lavoro.",
      "Gestire eventuali controversie derivanti dal rapporto.",
    ]),
    _Block.p("R8ed non gestisce l'elaborazione delle buste paga, i versamenti contributivi, i compensi o la stipulazione dei contratti di lavoro."),
    _Block.p("Resta ferma l'applicazione delle eventuali disposizioni di legge che attribuiscano obblighi o responsabilità al Gestore in relazione alle attività effettivamente svolte dalla piattaforma."),
  ]),
  _Section('8. Prenotazioni e gestione dei turni', [
    _Block.p("La gestione dei turni avviene attraverso gli strumenti messi a disposizione da R8ed."),
    _Block.p("Il datore di lavoro mantiene la responsabilità della selezione e della conferma dei lavoratori."),
    _Block.p("Il lavoratore è tenuto a rispettare gli impegni che abbia validamente assunto nei confronti del datore di lavoro."),
    _Block.p("In caso di mancata presentazione, ritardo, indisponibilità sopravvenuta o altra situazione che comprometta lo svolgimento del turno, il datore di lavoro è responsabile della gestione operativa del problema."),
    _Block.p("R8ed può mettere a disposizione strumenti di segnalazione relativi a comportamenti che compromettano l'affidabilità degli utenti."),
    _Block.p("Le segnalazioni non costituiscono automaticamente una prova definitiva di inadempimento."),
  ]),
  _Section('9. Passaporto delle Stelle e recensioni', [
    _Block.p("R8ed integra un sistema di reputazione denominato Passaporto delle Stelle."),
    _Block.p("Ogni profilo dispone di una sezione dedicata alle recensioni, che rimane presente anche quando non sono ancora state ricevute valutazioni."),
    _Block.p("La pubblicazione di una recensione è facoltativa."),
    _Block.p("Gli utenti possono ricevere recensioni da altri utenti o da clienti attraverso il sistema QR code."),
    _Block.p("Le recensioni possono riguardare:"),
    _Block.bullets([
      "Qualità del servizio.",
      "Professionalità.",
      "Affidabilità.",
      "Puntualità.",
      "Comportamento.",
      "Esperienza complessiva.",
    ]),
    _Block.p("Gli utenti si impegnano a pubblicare recensioni veritiere, pertinenti e basate su esperienze reali."),
    _Block.p("È vietato:"),
    _Block.bullets([
      "Pubblicare recensioni false o inventate.",
      "Manipolare artificialmente i punteggi.",
      "Pubblicare recensioni in cambio di vantaggi non dichiarati.",
      "Utilizzare il sistema per diffamare o danneggiare altri utenti.",
      "Pubblicare dati personali di terzi senza adeguata autorizzazione.",
      "Utilizzare QR code per generare valutazioni fraudolente.",
    ]),
    _Block.p("R8ed si riserva il diritto di verificare le segnalazioni e intervenire sulle recensioni che risultino in violazione dei presenti Termini o della normativa applicabile."),
    _Block.p("Gli utenti possono contestare una recensione attraverso gli strumenti di segnalazione messi a disposizione dalla piattaforma."),
  ]),
  _Section('10. Segnalazioni e affidabilità degli utenti', [
    _Block.p("Gli utenti possono segnalare comportamenti ritenuti scorretti, fraudolenti o incompatibili con le regole della piattaforma."),
    _Block.p("Le segnalazioni possono riguardare, a titolo esemplificativo:"),
    _Block.bullets([
      "Mancata presentazione a un turno confermato.",
      "Informazioni professionali false.",
      "Comportamenti inappropriati.",
      "Utilizzo fraudolento della piattaforma.",
      "Recensioni manipolate.",
      "Violazioni degli accordi presi tra le parti.",
      "Condotte potenzialmente illecite.",
    ]),
    _Block.p("R8ed può utilizzare le informazioni ricevute per valutare l'affidabilità degli account."),
    _Block.p("Le segnalazioni devono essere valutate con criteri ragionevoli, proporzionati e non discriminatori."),
    _Block.p("L'utente interessato deve poter conoscere, nei limiti consentiti dalla legge, le ragioni della misura adottata e presentare una contestazione."),
  ]),
  _Section('11. Sospensione e chiusura degli account', [
    _Block.p("R8ed si riserva il diritto di adottare misure nei confronti degli account che violino i presenti Termini o utilizzino impropriamente i servizi."),
    _Block.p("Le misure possono comprendere:"),
    _Block.bullets([
      "Avvertimento.",
      "Limitazione temporanea di alcune funzionalità.",
      "Sospensione temporanea dell'account.",
      "Limitazione della visibilità del profilo.",
      "Richiesta di verifica delle informazioni.",
      "Sospensione in attesa di accertamenti.",
      "Chiusura definitiva dell'account.",
    ]),
    _Block.p("La scelta della misura dipende dalla gravità della violazione, dalla sua ripetizione e dalle circostanze del caso."),
    _Block.p("Nei casi più gravi, R8ed può intervenire immediatamente, nel rispetto degli obblighi di motivazione e delle garanzie previste dalla normativa applicabile."),
    _Block.p("L'utente può presentare un reclamo attraverso il canale di assistenza ufficiale."),
  ]),
  _Section('12. Chat e comunicazioni', [
    _Block.p("R8ed mette a disposizione una chat interna per agevolare la comunicazione tra gli utenti."),
    _Block.p("Gli utenti si impegnano a utilizzare la chat esclusivamente per finalità legittime e pertinenti ai servizi offerti."),
    _Block.p("È vietato utilizzare la chat per:"),
    _Block.bullets([
      "Inviare contenuti offensivi o minacciosi.",
      "Realizzare truffe o attività fraudolente.",
      "Diffondere malware o contenuti dannosi.",
      "Inviare comunicazioni indesiderate in modo abusivo.",
      "Diffondere dati personali di terzi senza autorizzazione.",
      "Organizzare attività illecite.",
    ]),
    _Block.p("R8ed può intervenire in presenza di segnalazioni o violazioni, nel rispetto della normativa sulla protezione dei dati personali e della riservatezza delle comunicazioni."),
  ]),
  _Section('13. Localizzazione geografica', [
    _Block.p("R8ed può utilizzare la posizione geografica dell'utente per individuare e mostrare opportunità lavorative nelle vicinanze."),
    _Block.p("L'accesso alla posizione avviene secondo le autorizzazioni concesse dall'utente attraverso il dispositivo."),
    _Block.p("La localizzazione è utilizzata per migliorare la pertinenza dei risultati e facilitare la ricerca delle opportunità."),
    _Block.p("La concessione dell'accesso alla posizione può essere revocata attraverso le impostazioni del dispositivo, fermo restando che alcune funzionalità potrebbero risultare limitate."),
    _Block.p("Le modalità di raccolta, utilizzo, conservazione e condivisione dei dati di localizzazione sono descritte nell'Informativa Privacy."),
  ]),
  _Section('14. Pagamenti e costi', [
    _Block.p("Alla data di pubblicazione della presente versione, R8ed non prevede abbonamenti, commissioni o pagamenti obbligatori per l'utilizzo dei servizi."),
    _Block.p("I pagamenti relativi alle prestazioni professionali avvengono direttamente tra lavoratori e datori di lavoro, al di fuori della piattaforma."),
    _Block.p("R8ed non incassa né distribuisce tali compensi."),
    _Block.p("Eventuali future funzionalità a pagamento saranno disciplinate da condizioni specifiche e comunicate agli utenti prima della loro attivazione."),
  ]),
  _Section('15. Limitazioni di responsabilità', [
    _Block.p("R8ed opera come piattaforma digitale di supporto all'incontro tra lavoratori e datori di lavoro."),
    _Block.p("Nei limiti consentiti dalla legge, R8ed non garantisce:"),
    _Block.bullets([
      "L'effettiva selezione dei lavoratori.",
      "La conclusione di rapporti lavorativi.",
      "La correttezza assoluta delle informazioni inserite dagli utenti.",
      "La disponibilità continuativa di opportunità.",
      "L'affidabilità assoluta degli utenti.",
      "Il buon esito dei rapporti instaurati al di fuori della piattaforma.",
    ]),
    _Block.p("R8ed non è parte dei contratti stipulati direttamente tra lavoratori e datori di lavoro e non assume automaticamente gli obblighi derivanti da tali rapporti."),
    _Block.p("Ciascuna parte è responsabile delle proprie condotte e degli obblighi derivanti dai rapporti instaurati."),
    _Block.p("R8ed non assume automaticamente responsabilità per danni a persone o cose derivanti dalle prestazioni svolte dagli utenti."),
    _Block.p("Le presenti disposizioni non escludono né limitano responsabilità che non possono essere escluse o limitate ai sensi della legge, incluse quelle derivanti da condotte direttamente imputabili al Gestore."),
  ]),
  _Section('16. Proprietà intellettuale', [
    _Block.p("Il nome R8ed, il marchio, il logo, l'interfaccia, il design, il codice sorgente, i contenuti originali e gli elementi distintivi della piattaforma sono tutelati dalla normativa applicabile in materia di proprietà intellettuale."),
    _Block.p("È vietato copiare, distribuire, modificare, riprodurre o utilizzare tali elementi senza autorizzazione, salvo quanto consentito dalla legge."),
    _Block.p("Gli utenti mantengono i diritti sui contenuti originali da loro pubblicati, concedendo a R8ed una licenza non esclusiva, limitata alla durata e alle finalità necessarie per ospitare, visualizzare e distribuire tali contenuti nell'ambito dei servizi della piattaforma."),
  ]),
  _Section("17. Cancellazione dell'account", [
    _Block.p("L'utente può richiedere in qualsiasi momento la cancellazione del proprio account attraverso le funzionalità messe a disposizione da R8ed."),
    _Block.p("La cancellazione comporta l'avvio della procedura di eliminazione dei dati personali associati all'account, senza ingiustificato ritardo."),
    _Block.p("R8ed provvede alla cancellazione o all'anonimizzazione dei dati secondo quanto previsto dalla normativa applicabile."),
    _Block.p("Restano esclusi i dati che debbano essere conservati per adempiere obblighi di legge, accertare, esercitare o difendere un diritto in sede giudiziaria o per altre finalità legittime previste dalla normativa."),
    _Block.p("Gli eventuali dati presenti in copie di sicurezza saranno eliminati secondo i relativi cicli tecnici di sovrascrittura, con accesso limitato e senza ulteriore utilizzo ordinario."),
    _Block.p("La cancellazione dell'account non comporta automaticamente la cancellazione di dati personali che R8ed sia tenuta legalmente a conservare."),
    _Block.p("Le modalità specifiche sono descritte nell'Informativa Privacy."),
  ]),
  _Section('18. Modifiche ai Termini e Condizioni', [
    _Block.p("R8ed si riserva il diritto di aggiornare i presenti Termini per adeguarli a modifiche normative, tecniche, organizzative o funzionali della piattaforma."),
    _Block.p("Le modifiche sostanziali saranno comunicate agli utenti attraverso notifiche in-app o altri canali di comunicazione disponibili."),
    _Block.p("Quando richiesto dalla normativa o dalla natura della modifica, R8ed richiederà una nuova accettazione delle condizioni aggiornate."),
    _Block.p("Le modifiche non potranno pregiudicare retroattivamente diritti già acquisiti, salvo quanto consentito dalla legge."),
  ]),
  _Section('19. Reclami e controversie', [
    _Block.p("Gli utenti possono presentare reclami relativi all'utilizzo della piattaforma attraverso i canali ufficiali di assistenza di R8ed."),
    _Block.p("R8ed si impegna a esaminare le segnalazioni e a fornire riscontro entro tempi ragionevoli."),
    _Block.p("Le parti sono invitate a tentare una soluzione amichevole delle controversie prima di intraprendere eventuali azioni giudiziarie, senza pregiudicare il diritto di rivolgersi alle autorità competenti."),
    _Block.p("Per quanto riguarda i rapporti con gli utenti, si applica la legge italiana, fatti salvi i diritti inderogabili eventualmente riconosciuti ai consumatori dalla normativa applicabile."),
    _Block.p("Per le controversie, la competenza territoriale è determinata secondo le disposizioni di legge, compreso l'eventuale foro del consumatore."),
  ]),
  _Section('20. Disposizioni finali', [
    _Block.p("L'eventuale invalidità o inefficacia di una disposizione dei presenti Termini non comporta l'invalidità delle restanti disposizioni."),
    _Block.p("Il mancato esercizio di un diritto da parte di R8ed non costituisce rinuncia al medesimo."),
    _Block.p("I presenti Termini costituiscono la disciplina generale di utilizzo della piattaforma, unitamente alle eventuali condizioni specifiche e alle informative applicabili."),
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

class TermsAndCondition extends StatelessWidget {
  const TermsAndCondition({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _topBar(context, 'Dati e consenso'),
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
                          Text('Termini e Condizioni di utilizzo', style: GoogleFonts.montserrat(fontSize: 24, fontWeight: FontWeight.w800, color: _navy)),
                          const SizedBox(height: 4),
                          Text('Piattaforma R8ed', style: GoogleFonts.montserrat(fontSize: 15, fontWeight: FontWeight.w600, color: _navy)),
                          const SizedBox(height: 10),
                          Text('Ultimo aggiornamento: 20 novembre 2026', style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
                          Text('Versione: 1.0', style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final s in _sections) ...[
                      _buildSection(s),
                      const SizedBox(height: 18),
                    ],
                    Center(
                      child: Text('Fine del documento.', style: GoogleFonts.montserrat(fontSize: 13, fontWeight: FontWeight.w700, color: _grey)),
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
        return _list(b.items, null);
      case _Kind.numbered:
        return _list(b.items, (i) => '${i + 1}.');
      case _Kind.defs:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              for (final d in b.defs)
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
    }
  }

  /// [marker] null = pallino oro, altrimenti numerazione.
  Widget _list(List<String> items, String Function(int)? marker) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  marker == null
                      ? _bullet()
                      : SizedBox(
                    width: 26,
                    child: Text(
                      marker(i),
                      style: _body.copyWith(fontWeight: FontWeight.w800, color: _navy),
                    ),
                  ),
                  Expanded(child: Text(items[i], style: _body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}