# CutroGo — piano di completamento e messa in produzione

**Audit del repository:** 1 dicembre 2026
**Stato:** piano operativo aggiornato sul codice e sulla documentazione presenti nel repository.
**Obiettivo:** portare l’MVP a una release coerente, verificata e pronta per utenti reali.

## 1. Valutazione sintetica

CutroGo ha già una base applicativa concreta: monorepo Flutter/Next.js, schema Supabase versionato, policy RLS, workflow per le richieste dei titolari, gestione amministrativa dei cataloghi, upload di immagini e CI per lint, analisi, build e test automatici. La parte di sicurezza e il flusso di approvazione hanno più sostanza di un semplice prototipo.

Il repository, però, non documenta una release già pronta per il pubblico. Restano da chiudere soprattutto la correttezza dei contenuti, alcune funzioni previste ma non accessibili nell’app, la verifica end-to-end degli scenari reali e la preparazione alla distribuzione sugli store. Il blocco principale è editoriale e di rilascio, oltre che funzionale: il seed contiene dati dichiaratamente fittizi ma pubblicati, quindi non va usato come catalogo di produzione.

La pianificazione tecnica esistente ([CutroGo_Pianificazione_Tecnica.md](CutroGo_Pianificazione_Tecnica.md)) resta una buona descrizione dell’architettura desiderata. Questo documento la integra con una fotografia del codice attuale e una sequenza di lavoro orientata alla release.

### Decisione di prodotto: account personale e account attività/associazione

In fase di registrazione l’utente sceglie se creare un **account personale** o un **account attività/associazione**. Entrambi gli account hanno tutte le funzioni pubbliche dell’app; l’account attività/associazione mostra inoltre una sezione dedicata alla gestione delle proprie schede. L’opzione scelta identifica il tipo di esperienza e non equivale a una verifica legale o di proprietà.

La sezione aggiuntiva può consentire a un account attività di inviare la richiesta per una nuova scheda o chiedere l’associazione a una scheda esistente. La modifica effettiva dei dati resta disponibile solo dopo che un amministratore ha approvato una `business_membership` attiva. In questo modo la registrazione dà accesso al percorso per titolari, mentre le policy database già presenti continuano a determinare quali schede può modificare l’account.

Nel backend il tipo account va salvato in `profiles` con una migrazione e con valori ammessi espliciti; il client non deve potersi assegnare ruoli globali o membership attive. Gli account esistenti vanno migrati come personali per impostazione predefinita. Il pannello admin dovrebbe mostrare il tipo account durante la revisione delle richieste. Un account personale che in seguito rappresenta un’attività dovrà poter richiedere un cambio tipo controllato, senza perdere preferiti o cronologia; la richiesta non assegna da sola permessi di modifica.

## 2. Cosa c’è già

| Area | Stato rilevato |
|---|---|
| Backend | Migrazioni per comuni, attività, eventi, luoghi, servizi, preferiti, membership, orari, immagini e badge; seed locale; Edge Function per eliminazione account. |
| Sicurezza dati | RLS, privilegi espliciti, ruoli globali, membership per attività, RPC per invio/revisione richieste e test SQL di policy e privilegi. |
| App Flutter | Navigazione pubblica, home, elenchi e dettagli di attività/eventi/luoghi, ricerca, preferiti autenticati, login, profilo, area titolare e gestione orari/immagini. |
| Pannello web | Login riservato, dashboard, CRUD configurabile per cataloghi, categorie, richieste titolari, gestione ruoli e upload media. |
| Operatività | Guide per sviluppo locale, setup Supabase e checklist release; CI GitHub per admin e app mobile. |
| Design e brand | Tema chiaro/scuro, icone e loghi presenti per mobile e admin. |

## 3. Problemi e lacune da affrontare

### Bloccanti prima di una beta pubblica

1. **Contenuti di produzione assenti.** `supabase/seed.sql` descrive esplicitamente dati demo/fittizi, ma crea attività, eventi, luoghi e servizi con stato `published`. Usare un database resettato con questi dati esporrebbe informazioni non reali. Preparare e verificare un catalogo reale; impedire che il seed demo venga applicato agli ambienti hosted.
3. **Servizi utili non raggiungibili nel percorso pubblico.** Il backend e l’admin supportano `useful_services`, e il dettaglio mobile riconosce `services`, ma la navigazione e la lista mobile espongono soltanto attività, eventi e luoghi. Aggiungere una sezione accessibile, ricerca, dettaglio e collegamenti dalla home.
4. **Preferenza notifiche senza notifiche.** Il profilo salva `notifications_enabled` nei metadati e la UI parla di comunicazioni future. Per l’MVP rimuovere o rinominare la preferenza in modo trasparente; introdurre notifiche solo quando esistono token, consenso, backend di invio e gestione delle disiscrizioni.
5. **Account titolare e credenziali reali da validare.** Chiudere il collaudo di registrazione, conferma email, recupero password, deep link mobile, sessione scaduta, logout e cancellazione account con email/SMTP e redirect configurati per ambiente.
6. **Prontezza store non dimostrata.** Android usa attualmente una firma debug anche per il build `release` (`apps/mobile/android/app/build.gradle.kts`); verificare package ID, firma release, versionamento, privacy manifest/dichiarazioni richieste, icone, screenshot e flusso iOS su macOS/Xcode.

### Funzionalità e qualità da completare

- **Ricerca e scala dei cataloghi:** il repository mobile limita gli elenchi a 50 righe e filtra in memoria; il pannello restituisce al massimo 100 record. Aggiungere paginazione lato database/UI, ordinamento e filtri coerenti, più ricerca server-side quando il volume lo richiede.
- **Categorie:** verificare che categorie evento e filtri siano davvero esplorabili nell’app, non solo gestibili dal pannello. Valutare filtri utili per servizi e luoghi.
- **Preferiti:** il dettaglio consente di salvare attività, eventi e luoghi. Verificare che dalla lista preferiti si possano aprire record pubblicati, gestire contenuti rimossi e aggiornare lo stato del cuore senza dover riaprire la schermata. Non esiste un preferito per servizi.
- **Area titolare:** estendere il modulo oggi limitato a nome, descrizione, categoria, indirizzo/coordinate e telefono con email, sito, WhatsApp e immagini multiple/cover dove previsti. Aggiungere validazione, feedback di salvataggio e stato richiesta comprensibile; consentire la modifica dei dati prima dell’approvazione solo secondo le regole RLS.
- **Tipo account e accesso alla sezione attività:** la registrazione attuale chiede solo nome, email e password, mentre il profilo mostra “Le mie attività” a tutti gli account autenticati. Aggiungere scelta esplicita “Personale” / “Attività o associazione”, salvarla in `profiles`, e mostrare la sezione aggiuntiva solo agli account di tipo attività. Gli account personali continuano ad avere tutte le funzioni pubbliche; quelli attività vedono anche richieste e schede associate. L’approvazione della membership, non la scelta in registrazione, abilita la modifica della scheda.
- **Orari:** la UI permette aggiunta e rimozione ma non modifica diretta. Gestire fasce multiple, giorni chiusi e casi di apertura oltre mezzanotte secondo le regole di prodotto; mostrare “orari non disponibili” quando non verificati.
- **Admin:** migliorare paginazione, filtri per stato, ricerca e conferme per eliminazioni; mostrare errori comprensibili quando il caricamento fallisce. La dashboard conta tutti i record, non soltanto quelli pubblicati: distinguere bozze, pubblicati e archiviati per rendere i numeri utili.
- **Media:** completare il ciclo di vita delle immagini (sostituzione/rimozione e pulizia degli oggetti Storage non più referenziati), controllare alt text, dimensioni, formati e immagini mancanti. Verificare anche la configurazione dei bucket e la documentazione: il numero e i nomi dei bucket devono coincidere in config, migrazioni e runbook.
- **Stati vuoti e errori:** uniformare messaggi, retry e stati di caricamento nella app; evitare di mostrare dettagli tecnici o errori grezzi Supabase agli utenti finali.
- **Accessibilità e usabilità:** controllare contrasto in entrambi i temi, dimensioni caratteri, semantica dei controlli, tastiera/screen reader, layout su schermi piccoli e localizzazione delle date in `Europe/Rome`.
- **Dati e privacy:** predisporre informativa privacy, termini, contatti del titolare del trattamento, consenso e durata di conservazione; controllare i dati raccolti da profilo, immagini, ricerca indirizzi e log. Verificare le policy di store applicabili prima della pubblicazione.

## 4. Piano di lavoro per priorità

### P0 — Allineamento prodotto e messa in sicurezza dei contenuti

- [x] Separare chiaramente seed locale e dati hosted: seed automatico ridotto a Cutro/categorie, fixture UI spostate in un file non configurato, runbook aggiornato.
- [ ] Definire il catalogo minimo reale per Cutro: attività, categorie, eventi, luoghi e servizi utili. Per ogni voce stabilire proprietario del dato, fonte, data di verifica e responsabile degli aggiornamenti.
- [ ] Verificare telefoni, indirizzi, coordinate, orari, URL, diritti d’uso immagini, alt text e stato di pubblicazione prima di caricare contenuti reali.
- [x] Decidere il comportamento dei servizi urgenti/informativi: fonte e data obbligatorie alla pubblicazione, revisione ogni 90 giorni, avviso per le verifiche scadute e disclaimer per le emergenze.
- [x] Confermare i servizi utili nell’MVP pubblico e completare il percorso pubblico già predisposto.

**Criterio di uscita:** nessun dato fittizio o dimostrativo è visibile agli utenti negli ambienti hosted; tutti i contenuti pubblicati hanno una fonte/proprietario e una verifica editoriale.

### P1 — Completamento dell’esperienza mobile MVP

- [x] Aggiungere alla registrazione la scelta fra account personale e account attività/associazione, con descrizioni chiare delle funzionalità comuni e aggiuntive; per account attività raccogliere anche il nome dell’attività/associazione senza presentarlo come verifica già avvenuta.
- [x] Aggiungere una migrazione per il tipo account in `profiles`, valori validi e default `personal` per gli utenti esistenti. Salvare la scelta iniziale tramite un percorso di signup controllato; non usare un campo modificabile dal client come autorizzazione. *(Implementazione completata; test SQL locale non eseguito: CLI Supabase e Docker non disponibili in questo ambiente.)*
- [x] Nel profilo/navigazione mostrare l’accesso all’area attività solo per account attività/associazione; gli account personali possono inviare una richiesta di cambio tipo soggetta ad approvazione admin.
- [x] Nell’area attività distinguere assenza di schede, nuove schede/associazioni in revisione, associazione approvata e rifiutata; modifiche e upload restano riservati alle membership attive.
- [x] Mostrare nell’admin il tipo account e i dati dichiarati dal richiedente come supporto alla revisione, senza considerarli prova automatica di titolarità; aggiunta coda di revisione per i cambi tipo.
- [x] Aggiungere “Servizi utili” alla home e alla navigazione/esplorazione mobile; collegare lista e dettaglio, ricerca e apertura telefono/sito/mappa. *(Verificato con analyze e widget test mobile.)*
- [x] Aggiungere filtri di categoria agli eventi. *(Filtri server-side per categorie attive, coerenti con ricerca, paginazione e refresh.)*
- [x] Definire i campi di ricerca: attività (nome, descrizione breve, indirizzo, telefono, email), luoghi (nome, descrizione, indirizzo), servizi (titolo, categoria, descrizione, indirizzo, telefono).
- [x] Migliorare gli elenchi con paginazione/caricamento progressivo, refresh e gestione degli errori; filtri e ricerca sono eseguiti lato database. *(Flutter analyze e test widget passano.)*
- [x] Completare il flusso preferiti dalla lista e dettaglio, inclusi stati anonimo, autenticato, vuoto e record non più pubblicato; la lista si aggiorna al ritorno dal dettaglio.
- [ ] Rivedere login e registrazione, recupero password, conferma email e redirect/deep link su Android e iOS.
- [ ] Completare i campi e la presentazione della scheda titolare; mostrare chiaramente richiesta pendente, approvata o respinta e cosa può fare l’utente in ciascuno stato.
- [x] Rendere il profilo veritiero rispetto alle funzioni disponibili: rimuovere/riformulare preferenze notifiche non operative; chiarire dati facoltativi e possibilità di cancellare l’account. *(Rimossa la preferenza notifiche fittizia; l’account resta eliminabile dal profilo.)*
- [ ] Standardizzare le date e gli orari in italiano e `Europe/Rome`; controllare eventi passati, annullati e senza data di fine.

**Criterio di uscita:** un utente anonimo esplora tutte le sezioni MVP; un account personale registrato gestisce profilo e preferiti e non vede l’area attività; un account attività/associazione mantiene le stesse funzioni pubbliche e vede l’area aggiuntiva; può inviare richieste e, dopo approvazione, modificare soltanto le schede associate.

### P2 — Back office e gestione editoriale

- [x] Aggiungere filtri per stato e paginazione nelle tabelle admin; distinguere chiaramente bozze, in revisione, pubblicate, sospese/annullate e archiviate. *(Filtri di ricerca/stato e pagine successive implementati, inclusi gli orari.)*
- [x] Migliorare dashboard con contatori per stato, richieste pendenti e contenuti prossimi alla revisione/scadenza. *(Contatori per stato e richieste pending; servizi da verificare dopo 90 giorni o senza fonte/data, altri contenuti pubblicati non aggiornati da 90 giorni.)*
- [ ] Completare l’editing dei campi e delle relazioni necessarie per contenuti reali; verificare flusso categorie, orari, coordinate e media per ogni risorsa.
- [x] Rendere la revisione delle richieste completa: identificare il richiedente, visualizzare i dati inviati, motivare il rifiuto e registrare chi/quando ha deciso. *(Il flusso attuale non prevede allegati; motivo obbligatorio e audit SQL implementati. La verifica pgTAP resta da eseguire quando Docker sarà disponibile.)*
- [x] Aggiungere controlli di conferma e vincoli UX per eliminazione/archiviazione, evitando cancellazioni accidentali di dati collegati. *(Conferma per archiviazione ed eliminazione con avviso di irreversibilità/collegamenti.)*
- [x] Fornire una procedura editoriale documentata per verificare e aggiornare servizi pubblici, con fonti, date e revisione ogni 90 giorni.

**Criterio di uscita:** un editor può gestire il catalogo senza SQL; un amministratore può controllare richieste e ruoli; operazioni e stati sono comprensibili e recuperabili.

### P3 — Verifica tecnica, sicurezza e resilienza

- [ ] Eseguire i comandi già documentati in `docs/operations/release-checklist.md` e correggere tutti gli errori: lint/typecheck/build admin, format/analyze/test Flutter, test database Supabase. *(Admin lint, TypeScript e build; Flutter format, analyze, test widget e build Android debug passano. Test DB bloccati: CLI Supabase e Docker non disponibili.)*
- [ ] Eseguire prove end-to-end su staging con account anonimo, utente, titolare, editor, admin e super admin; provare isolamento tra due attività, accesso ai dati pending, upload e cancellazione account.
- [ ] Verificare migrazioni applicate a un database vuoto e a staging; controllare che le migrazioni siano ripetibili e non dipendano da modifiche manuali.
- [x] Ampliare la CI con test SQL/RLS (avvio Supabase locale o job equivalente) e controlli di build mobile coerenti; mantenere i segreti fuori dai log e dai client. *(Workflow aggiunto; esito del job GitHub da verificare dopo push.)*
- [ ] Verificare i redirect Auth per ogni ambiente, provider email/SMTP, scadenza sessioni, rate limiting e configurazione CAPTCHA/anti-abuso se necessaria.
- [ ] Verificare upload malevoli o file sovradimensionati, autorizzazioni Storage per ogni ruolo, pulizia dopo eliminazione account e accessibilità degli URL pubblici.
- [ ] Predisporre log senza dati personali non necessari, monitoraggio errori, allarmi e procedura di risposta a incidenti.
- [ ] Configurare backup, definire RPO/RTO e svolgere una prova di ripristino prima della produzione.

**Criterio di uscita:** tutti i controlli automatizzati passano; i casi critici sono stati provati su staging; backup e ripristino sono documentati e verificati.

### P4 — Preparazione al rilascio e operatività

- [ ] Creare/configurare progetti Supabase distinti per staging e produzione e deployment admin; documentare URL canonici, domini, callback e responsabili.
- [ ] Configurare build Android firmata con chiave release custodita fuori dal repository; configurare Bundle ID/identificativi iOS e verificare la build su macOS/Xcode e dispositivi reali.
- [ ] Completare icone, schermate store, descrizioni, versione, changelog, link supporto, privacy policy e termini.
- [ ] Eseguire beta interna con cittadini e titolari; raccogliere problemi su onboarding, accuratezza dei dati, leggibilità e prestazioni.
- [ ] Preparare checklist di pubblicazione, rollback, gestione segnalazioni e aggiornamento contenuti dopo il lancio.
- [x] Rimuovere testi standard di bootstrap Next.js non più pertinenti e aggiornare `apps/admin/README.md` con setup, permessi, funzionalità e release specifiche del progetto.
- [x] Rivedere `pubspec.yaml` e metadati app: sostituire descrizione generica “A new Flutter project” con descrizione CutroGo e allineare la documentazione di progetto.

**Criterio di uscita:** build firmate installate e verificate, account e domini di produzione configurati, supporto e materiali di pubblicazione pronti, beta senza problemi bloccanti.

## 5. Miglioramenti strutturali consigliati

Questi interventi non devono ritardare la prima release se non risolvono un difetto concreto, ma riducono la manutenzione futura:

- **Mobile:** organizzare codice e stato per feature; spostare query da widget a repository/provider testabili e introdurre modelli tipizzati al posto di mappe dinamiche; centralizzare errori e autenticazione.
- **Admin:** estrarre validazioni Zod specifiche per risorsa, rendere paginazione e conteggi espliciti e introdurre una traccia minima delle modifiche editoriali.
- **Contratti dati:** generare o mantenere tipi Supabase per TypeScript e Dart e verificare automaticamente i campi richiesti dalle query.
- **Ricerca:** valutare ricerca full-text PostgreSQL e indici solo quando i contenuti reali e l’uso ne dimostrano il bisogno; evitare di aggiungere un servizio di ricerca separato per l’MVP.
- **Osservabilità:** separare errori destinati all’utente dai dettagli diagnostici, aggiungere correlation ID dove possibile e non registrare email/token o contenuti privati nei log.
- **Design system:** riusare componenti e stati UI coerenti fra schermate, consolidare le traduzioni e verificare l’accessibilità durante lo sviluppo.

## 6. Scenari minimi di accettazione

Prima di dichiarare CutroGo pronto, verificare almeno questi percorsi su staging con dati realistici:

1. Un visitatore apre l’app senza account, trova un’attività, un evento, un luogo e un servizio, consulta il dettaglio e apre il contatto o la mappa.
2. Un utente si registra, conferma l’email, accede, salva e rimuove preferiti, modifica i dati profilo, esce e richiede la cancellazione account.
3. In registrazione un utente sceglie account personale oppure attività/associazione; entrambi accedono alle funzioni pubbliche, ma solo il secondo vede l’area attività. Gli account esistenti sono classificati come personali finché non completano la procedura di cambio tipo.
4. Un account attività/associazione invia una nuova attività; il record resta non pubblicato fino alla revisione; un account personale non può inviare richieste dall’area titolari; un altro titolare non può leggere/modificare la richiesta; il richiedente non può auto-approvarsi.
5. Un admin approva e respinge richieste; l’esito e lo stato risultano corretti nell’app e nel pannello.
6. Un titolare attivo modifica soltanto le attività a cui è associato, inclusi orari e immagini; non può cambiare ruolo, stato di pubblicazione o dati protetti.
7. Un editor pubblica e aggiorna tutte le tipologie di contenuto; un utente anonimo vede solo contenuti pubblicati.
8. Un super admin assegna/revoca ruoli; l’ultimo super admin non può essere rimosso; editor e admin non possono gestire ruoli globali.
9. Upload, sostituzione/rimozione immagini, logout, sessione scaduta, rete assente, errore backend e stato senza risultati hanno esiti comprensibili e non lasciano dati incoerenti.

## 7. Ordine consigliato e definizione di “pronto”

1. **Prima:** P0, in particolare dati reali, separazione del seed e correzione del comune.
2. **Poi:** P1 e P2 per chiudere il percorso pubblico e gli strumenti editoriali dell’MVP.
3. **Prima della beta:** P3, test end-to-end e prova di backup/ripristino.
4. **Prima della pubblicazione:** P4, build firmate e verifica con utenti reali.

CutroGo può essere dichiarato **pronto per una beta controllata** quando i criteri P0–P3 sono soddisfatti, gli scenari minimi passano su staging e i contenuti esposti sono verificati. Può essere dichiarato **pronto per il pubblico** solo dopo P4, la verifica delle policy privacy/store e l’accettazione dei responsabili editoriali sui contenuti.

## 8. Note sull’audit

- L’analisi iniziale ha esaminato struttura, schermate, repository, migrazioni, seed, documenti e workflow presenti nel repository; il lavoro successivo ha completato le modifiche locali descritte sopra.
- Verifiche locali eseguite: lint/typecheck/build admin e format/analyze/test widget/build Android debug. I test Supabase, deployment, prove end-to-end e verifiche su progetti hosted non sono stati eseguiti in questo ambiente.
- La presenza di codice o documentazione non dimostra che SMTP, ambienti hosted, dominio, backup o account store siano già configurati: questi elementi richiedono verifica operativa.
- Al momento dell’analisi la working tree riportava una modifica già presente a `apps/mobile/pubspec.lock`; non è stata modificata nell’ambito di questo piano.
