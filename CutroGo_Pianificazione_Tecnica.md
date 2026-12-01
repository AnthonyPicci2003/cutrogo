# CutroGo --- Piano tecnico e operativo

## Specifica di prodotto, architettura e bootstrap del monorepo

**Versione:** 1.3\
**Data:** 28 novembre 2026\
**Stato:** Riferimento architetturale per il monorepo in implementazione\
**Client mobile:** Flutter (Android e iOS)\
**Backend:** Supabase (PostgreSQL, Auth, Storage, Row Level Security)\
**Web administration:** Next.js (App Router, TypeScript)\
**Push notifications:** Firebase Cloud Messaging (FCM), implementazione
futura\
**Repository:** monorepo GitHub CutroGo; stato di implementazione e attività
aperte sono tracciati in [CutroGo_Piano_Completamento.md](CutroGo_Piano_Completamento.md).

------------------------------------------------------------------------

# 1. Executive summary

CutroGo sarà una nuova piattaforma digitale indipendente dedicata
inizialmente a Cutro. Il prodotto iniziale comprenderà:

1.  Un'app mobile Flutter con esperienza per cittadini/visitatori e dashboard riservata ai titolari delle attività.
2.  Un'applicazione web Next.js per amministratori ed editor.
3.  Un backend Supabase condiviso, con PostgreSQL come fonte unica dei dati.
4.  Un sistema di autenticazione e autorizzazione basato su Supabase Auth, ruoli e associazioni utente-attività.
5.  Uno storage centralizzato per immagini e contenuti multimediali.

L’obiettivo è portare il progetto a una prima versione **realmente
funzionante**, non a un prototipo composto da schermate statiche o dati
simulati. Questo documento descrive architettura e requisiti; per lo stato
del codice e la sequenza operativa fa fede il piano di completamento.

La prima release dovrà consentire a chiunque di consultare i contenuti pubblici anche senza account; offrire ai cittadini la registrazione facoltativa per le funzionalità personali; autenticare titolari e amministratori; permettere ai titolari di creare e gestire la propria scheda dall'app Flutter (con eventuale approvazione amministrativa prima della pubblicazione), gestire l'intero catalogo dal pannello web e visualizzare nell'app i contenuti pubblicati.

## 1.1 Perimetro della prima versione

### Incluso nell'MVP

-   Home e navigazione principale.
-   Directory delle attività commerciali e professionali.
-   Categorie e ricerca delle attività.
-   Scheda di dettaglio dell'attività.
-   Eventi e manifestazioni.
-   Calendario/lista eventi e dettaglio evento.
-   Sezione Scopri Cutro con luoghi di interesse.
-   Preferiti locali o associati all'account, secondo la scelta
    implementativa.
-   Servizi utili e numeri informativi, con fonte e data di
    aggiornamento.
-   Profilo e autenticazione utente.
-   Registrazione/accesso come titolare di attività dall'app Flutter.
-   Dashboard mobile per il titolare: creazione della scheda, modifica dei dati, gestione di contatti, orari e immagini e consultazione dello stato della richiesta.
-   Associazione verificata tra account e una o più attività, con permessi limitati alle attività assegnate.
-   Pannello Next.js per gestione globale di attività, categorie, eventi, luoghi e servizi, inclusa revisione e approvazione delle richieste inviate dai titolari.
-   Upload immagini su Supabase Storage.
-   Ruoli e autorizzazioni.
-   Ambiente locale, staging e produzione.
-   Migrazioni SQL versionate.
-   Logging, gestione errori e test essenziali.

### Escluso dalla prima versione

Le offerte e promozioni commerciali, i coupon e la relativa gestione
sono esclusi dall'MVP e vengono spostati tra le implementazioni future.

Sono inoltre future estensioni:

-   Notifiche push tramite FCM.
-   CutroGo Card.
-   Marketplace ed e-commerce.
-   Pagamenti.
-   Prenotazioni con workflow completo.
-   Assistente AI.
-   Recensioni pubbliche.
-   Bacheca annunci e messaggistica.
-   Espansione multi-comune, oltre alla predisposizione architetturale.
-   Analytics commerciali avanzate.

**Nota:** l'MVP può prevedere una struttura dati predisposta per
estensioni future, ma non deve esporre schermate incomplete o
funzionalità finte.

------------------------------------------------------------------------

# 2. Obiettivi e principi architetturali

## 2.1 Obiettivi

-   Realizzare una prima app pubblicabile e utilizzabile.
-   Consentire agli amministratori di aggiornare i contenuti senza
    intervenire sul codice.
-   Evitare duplicazione dei dati tra app mobile e pannello web.
-   Mantenere costi iniziali contenuti.
-   Garantire sicurezza a livello database, non soltanto a livello UI.
-   Rendere il progetto manutenibile da altri sviluppatori.
-   Consentire l'aggiunta futura di FCM senza riscrivere il dominio
    applicativo.

## 2.2 Principi

1.  **Single source of truth:** Supabase PostgreSQL è la fonte unica dei
    dati.
2.  **API e policy sicure:** la sicurezza è applicata nel database
    tramite RLS e vincoli.
3.  **No secrets nel client:** le chiavi privilegiate non devono mai
    essere incluse nell'app Flutter o nel bundle Next.js.
4.  **Feature-first:** il codice mobile è organizzato per funzionalità
    di dominio.
5.  **Type safety:** TypeScript sul web e modelli tipizzati in Dart.
6.  **Database migrations first:** ogni modifica allo schema è una
    migration SQL versionata.
7.  **No fake functionality:** ogni pulsante visibile deve eseguire
    un'azione reale o essere chiaramente disabilitato/non presente.
8.  **Progressive delivery:** prima un MVP verticale completo, poi le
    estensioni.

------------------------------------------------------------------------

# 3. Architettura complessiva

## 3.1 Diagramma logico

``` mermaid
flowchart TB
    U1[Cittadino / Visitatore]
    U2[Titolare attività]
    U3[Amministratore / Editor]

    subgraph CLIENTS[Client]
      APP[Flutter Android / iOS: area pubblica + dashboard titolare]
      WEB[Next.js Admin Web]
    end

    subgraph SUPABASE[Supabase Project]
      AUTH[Supabase Auth]
      API[PostgREST / Supabase API]
      DB[(PostgreSQL)]
      STORAGE[Supabase Storage]
      EDGE[Edge Functions - solo se necessarie]
    end

    U1 --> APP
    U2 --> APP
    U3 --> WEB
    APP --> AUTH
    APP --> API
    APP --> STORAGE
    WEB --> AUTH
    WEB --> API
    WEB --> STORAGE
    API --> DB
    EDGE --> DB
```

Supabase gestisce autenticazione, database, storage e accesso ai dati.
Flutter e Next.js utilizzano lo stesso progetto Supabase e rispettano le
medesime policy di sicurezza.

## 3.2 Responsabilità dei componenti

  Componente         Responsabilità
  ------------------ ----------------------------------------------
  Flutter            Esperienza pubblica e dashboard titolare per attività
  Next.js            Back-office globale per amministratori ed editor
  Supabase Auth      Identità, sessioni e recupero credenziali
  PostgreSQL         Dati applicativi e relazioni
  RLS                Autorizzazioni a livello riga, incluse membership per attività
  Supabase Storage   Immagini e file
  Supabase CLI       Sviluppo locale e migrazioni
  GitHub Actions     Verifiche automatiche e CI
  FCM                Push mobile, in una fase futura

## 3.3 Comunicazione tra client e backend

Per l'MVP Flutter e Next.js possono usare gli SDK Supabase ufficiali per
le operazioni CRUD, purché le policy RLS siano complete e testate.

Le operazioni privilegiate o che richiedono segreti devono essere
eseguite esclusivamente lato server, tramite Server Actions, Route
Handlers o Edge Functions con controlli espliciti.

Non introdurre un backend NestJS separato nella prima versione:
aggiungerebbe un ulteriore servizio, deployment e livello di
manutenzione senza un requisito attuale che lo giustifichi.

Un backend dedicato potrà essere introdotto se emergeranno esigenze
concrete di integrazione, logica complessa, API pubbliche o processi
asincroni.

------------------------------------------------------------------------

# 4. Struttura della repository

Si raccomanda un monorepo per mantenere app mobile, pannello web,
database e documentazione nello stesso repository.

``` text
cutrogo/
├── apps/
│   ├── mobile/                  # Flutter
│   │   ├── android/
│   │   ├── ios/
│   │   ├── assets/
│   │   ├── lib/
│   │   ├── test/
│   │   └── pubspec.yaml
│   │
│   └── admin/                   # Next.js
│       ├── public/
│       ├── src/
│       │   ├── app/
│       │   ├── components/
│       │   ├── features/
│       │   ├── lib/
│       │   └── types/
│       ├── tests/
│       ├── package.json
│       └── next.config.ts
│
├── supabase/
│   ├── config.toml
│   ├── migrations/
│   ├── seed.sql
│   └── tests/
│
├── docs/
│   ├── product/
│   ├── architecture/
│   ├── database/
│   ├── operations/
│   └── decisions/
│
├── scripts/
├── .github/
│   └── workflows/
├── .gitignore
├── .editorconfig
├── README.md
└── LICENSE
```

Non è necessario creare da subito tutte le cartelle vuote. La struttura
va popolata progressivamente.

## 4.1 Convenzioni Git

Branch consigliati:

-   `main`: codice stabile e rilasciabile.
-   `develop`: integrazione del lavoro, se il team ne ha bisogno.
-   `feature/<nome>`: nuove funzionalità.
-   `fix/<nome>`: correzioni.
-   `chore/<nome>`: manutenzione e configurazioni.

Commit in formato Conventional Commits:

-   `feat: add business directory`
-   `fix: correct event date filtering`
-   `chore: configure supabase`
-   `docs: add deployment guide`
-   `test: add business repository tests`

Ogni PR deve includere descrizione, test eseguiti e impatto su
database/configurazione.

------------------------------------------------------------------------

# 5. Stack tecnologico raccomandato

Le versioni effettive vanno fissate all'avvio, utilizzando release
stabili e compatibili. Evitare di aggiornare dipendenze principali senza
una verifica.

## 5.1 Mobile

  -----------------------------------------------------------------------
  Tecnologia                          Utilizzo
  ----------------------------------- -----------------------------------
  Flutter stable                      Framework

  Dart stable                         Linguaggio

  `supabase_flutter`                  Auth, database e storage

  `flutter_riverpod`                  Stato e dependency injection

  `go_router`                         Navigazione

  `freezed` / `json_serializable`     Modelli e serializzazione, se utili

  `cached_network_image`              Cache immagini

  `url_launcher`                      Telefono, web, mappe e WhatsApp

  `intl`                              Date e localizzazione
  -----------------------------------------------------------------------

Preferire pacchetti mantenuti e verificare compatibilità prima di
aggiungerli. Non introdurre librerie per funzionalità non ancora
richieste.

## 5.2 Web admin

  Tecnologia                  Utilizzo
  --------------------------- -------------------------------
  Next.js App Router          Framework web
  TypeScript                  Tipizzazione
  React                       UI
  Supabase SSR                Sessioni server-side
  `@supabase/supabase-js`     Client Supabase
  Zod                         Validazione input
  React Hook Form             Form complessi, se necessario
  Tailwind CSS                Styling
  UI components accessibili   Componenti condivisi

L'autenticazione web deve utilizzare il pattern SSR ufficiale Supabase
per Next.js, con cookie e verifica della sessione lato server. Non
affidarsi soltanto a controlli client-side.

## 5.3 Backend e infrastruttura

-   Supabase PostgreSQL.
-   Supabase Auth.
-   Supabase Storage.
-   RLS.
-   Supabase CLI.
-   GitHub Actions.
-   Firebase Cloud Messaging in fase futura.

## 5.4 Gestione mappa

Per la prima versione isolare il provider cartografico dietro un
servizio/interfaccia. Valutare OpenStreetMap con un provider tile
conforme ai relativi termini oppure Google Maps, considerando costi,
quote, attribuzione e condizioni d'uso.

Non effettuare scraping di tile o servizi cartografici.

------------------------------------------------------------------------

# 6. Modello dati iniziale

Il database deve essere relazionale, normalizzato dove serve e
progettato per contenuti territoriali.

## 6.1 Multi-comune predisposto, non esposto nell'MVP

Creare una tabella `municipalities` con Cutro come primo record. Le
entità territoriali principali potranno contenere `municipality_id`.

Nella prima release l'interfaccia mostrerà esclusivamente Cutro.
Non realizzare subito una gestione multi-tenant complessa.

## 6.2 Tabelle principali

### `municipalities`

-   `id` UUID primary key
-   `name` text not null
-   `slug` text unique not null
-   `province` text
-   `region` text
-   `country_code` text default `IT`
-   `created_at` timestamptz

### `profiles`

Estensione applicativa collegata a `auth.users`.

-   `id` UUID primary key references `auth.users(id)`
-   `display_name` text
-   `avatar_path` text
-   `created_at` timestamptz
-   `updated_at` timestamptz

Non copiare password o credenziali in questa tabella.

### `user_roles`

-   `user_id` UUID references `auth.users(id)`
-   `role` enum: `super_admin`, `admin`, `editor`
-   `created_at` timestamptz
-   Primary key composta (`user_id`, `role`)

I privilegi globali sono assegnati esclusivamente da un super admin o da una procedura server-side protetta. Un utente non può auto-assegnarsi ruoli amministrativi. Il fatto di essere titolare viene invece determinato dalle associazioni nella tabella `business_memberships`, non da un ruolo globale che conceda accesso a tutte le attività.

### `business_memberships`

Creare questa tabella nella migration dopo `businesses`, così da poter definire la foreign key verso la tabella delle attività.

Associa gli account alle attività che possono gestire. Supporta attività con più referenti e utenti che gestiscono più attività.

-   `id` UUID primary key
-   `business_id` UUID references `businesses(id)`
-   `user_id` UUID references `auth.users(id)`
-   `membership_role` enum: `owner`, `manager`
-   `status` enum: `pending`, `active`, `revoked`
-   `created_at` timestamptz
-   `updated_at` timestamptz
-   Vincolo unique (`business_id`, `user_id`)

La creazione di una richiesta di associazione non deve concedere automaticamente accesso in scrittura: l'associazione diventa `active` dopo una verifica/approvazione, oppure tramite un flusso di verifica dell'identità del titolare definito dal prodotto. Le policy RLS autorizzano la gestione solo per membership `active`.

### `business_categories`

-   `id` UUID
-   `name` text
-   `slug` text unique
-   `description` text nullable
-   `sort_order` integer
-   `is_active` boolean
-   `created_at` timestamptz

### `businesses`

-   `id` UUID
-   `municipality_id` UUID
-   `category_id` UUID
-   `name` text not null
-   `slug` text not null
-   `short_description` text
-   `description` text
-   `logo_path` text
-   `address` text
-   `phone` text
-   `email` text
-   `website_url` text
-   `whatsapp_number` text
-   `latitude` numeric nullable
-   `longitude` numeric nullable
-   `status` enum: `draft`, `pending`, `published`, `suspended`,
    `archived`
-   `created_by` UUID references `auth.users(id)`
-   `created_at` timestamptz
-   `updated_at` timestamptz

Vincolo unique consigliato: (`municipality_id`, `slug`).

### `business_images`

-   `id` UUID
-   `business_id` UUID
-   `storage_path` text
-   `alt_text` text
-   `sort_order` integer
-   `created_at` timestamptz

### `business_hours`

-   `id` UUID
-   `business_id` UUID
-   `weekday` smallint (0-6, convenzione documentata)
-   `opens_at` time nullable
-   `closes_at` time nullable
-   `is_closed` boolean default false

Gestire pause e più fasce giornaliere con una struttura che consenta più
record per giorno; evitare di assumere un solo intervallo di apertura.

### `events`

-   `id` UUID
-   `municipality_id` UUID
-   `title` text not null
-   `slug` text not null
-   `summary` text
-   `description` text
-   `cover_path` text
-   `starts_at` timestamptz not null
-   `ends_at` timestamptz nullable
-   `venue_name` text
-   `address` text
-   `latitude` numeric nullable
-   `longitude` numeric nullable
-   `organizer_name` text
-   `contact_url` text
-   `price_label` text
-   `status` enum: `draft`, `pending`, `published`, `cancelled`,
    `archived`
-   `created_by` UUID
-   `created_at` timestamptz
-   `updated_at` timestamptz

### `event_categories`

-   `id` UUID
-   `name` text
-   `slug` text unique
-   `sort_order` integer
-   `is_active` boolean

### `event_category_links`

-   `event_id` UUID
-   `category_id` UUID
-   Primary key composta

### `places`

Luoghi di interesse turistico e culturale.

-   `id` UUID
-   `municipality_id` UUID
-   `name` text
-   `slug` text
-   `description` text
-   `cover_path` text
-   `address` text
-   `latitude` numeric
-   `longitude` numeric
-   `website_url` text
-   `status` enum
-   `created_at` timestamptz
-   `updated_at` timestamptz

### `useful_services`

-   `id` UUID
-   `municipality_id` UUID
-   `title` text
-   `category` text
-   `description` text
-   `phone` text
-   `website_url` text
-   `address` text
-   `source_url` text
-   `verified_at` timestamptz
-   `status` enum
-   `created_at` timestamptz
-   `updated_at` timestamptz

### `favorites`

-   `id` UUID
-   `user_id` UUID
-   `entity_type` enum: `business`, `event`, `place`
-   `entity_id` UUID
-   `created_at` timestamptz

Valutare vincoli e indici per evitare duplicati. Poiché `entity_id`
punta a tabelle differenti, la coerenza referenziale non è garantita da
una FK semplice: implementare una soluzione esplicita, oppure usare
tabelle separate (`favorite_businesses`, `favorite_events`,
`favorite_places`). Per un MVP robusto sono preferibili tabelle
separate.

### Tabelle tecniche future

Non necessarie per l'MVP, ma da documentare:

-   `device_tokens` per FCM.
-   `notification_preferences`.
-   `notification_logs`.
-   `promotions`.
-   `coupons`.
-   `coupon_redemptions`.

Non creare queste tabelle se non vengono utilizzate o se non è stata
definita la relativa policy.

## 6.3 Regole database

-   UUID generati lato database.
-   `created_at` e `updated_at` con default e trigger dove appropriato.
-   Foreign key con `ON DELETE` scelto esplicitamente.
-   Indici su foreign key e campi di ricerca.
-   Indici parziali per contenuti pubblicati.
-   Vincoli di validazione per coordinate e orari.
-   Slug univoci nel relativo ambito.
-   Date evento salvate in `timestamptz`.
-   Date mostrate nella timezone `Europe/Rome`.
-   Soft delete solo dove esiste una necessità di audit o recupero; non
    applicarlo indiscriminatamente.

------------------------------------------------------------------------

# 7. Sicurezza e Row Level Security

RLS è obbligatoria su tutte le tabelle esposte tramite API Supabase.

## 7.1 Matrice autorizzazioni

  Risorsa               Anonimo   Utente autenticato                         Editor/Admin
  --------------------- --------- ------------------------------------------ -----------------------
  Attività pubblicate   SELECT    SELECT                                     CRUD autorizzato
  Attività draft        No        Solo se membership attiva sull'attività   CRUD autorizzato
  Membership attività   No        SELECT proprie; nessuna auto-attivazione  Gestione protetta
  Eventi pubblicati     SELECT    SELECT                  CRUD autorizzato
  Eventi draft          No        No                      CRUD autorizzato
  Luoghi pubblicati     SELECT    SELECT                  CRUD autorizzato
  Servizi pubblicati    SELECT    SELECT                  CRUD autorizzato
  Profilo personale     No        SELECT/UPDATE proprio   Secondo policy
  Preferiti             No        CRUD propri             No accesso automatico
  Ruoli                 No        No                      Gestione protetta

Il ruolo non deve essere accettato da un campo liberamente modificabile
dal client.

## 7.2 Principi di sicurezza

-   Abilitare RLS su ogni tabella accessibile dal client.
-   Scrivere policy esplicite per SELECT, INSERT, UPDATE e DELETE.
-   Verificare che un titolare possa leggere/modificare soltanto le attività per cui possiede una membership attiva.
-   Un titolare non può approvare la propria richiesta, attivare membership, modificare ruoli globali o pubblicare contenuti se la policy richiede revisione amministrativa.
-   Proteggere le funzioni che verificano i ruoli da escalation di
    privilegi.
-   Non usare la `service_role` key in Flutter, browser o variabili
    `NEXT_PUBLIC_*`.
-   Utilizzare la publishable/anon key solo insieme a RLS correttamente
    configurata.
-   Validare input sia lato UI sia lato database.
-   Limitare dimensioni, MIME type e percorsi degli upload.
-   Applicare rate limit dove necessario.
-   Non esporre dati personali o bozze tramite query pubbliche.

Le policy vanno testate con utenti di ruoli differenti. Nascondere un
pulsante nella UI non costituisce una misura di sicurezza.

## 7.3 Storage

Bucket suggeriti:

-   `business-media`
-   `event-media`
-   `place-media`
-   `user-avatars`

Per le immagini pubbliche si può usare un bucket pubblico, dopo aver
valutato che i file non contengano dati riservati. Gli upload e le
modifiche devono comunque essere autorizzati con policy Storage.

Non rendere pubblici documenti privati o file contenenti dati personali.

------------------------------------------------------------------------

# 8. Bootstrap dalla repository vuota

Questa sezione definisce l'ordine operativo per trasformare la
repository GitHub già creata in un progetto funzionante.

## 8.1 Prerequisiti

Installare e verificare:

-   Git.
-   Flutter SDK stable.
-   Dart incluso in Flutter.
-   Android Studio e Android SDK.
-   Xcode su macOS per build iOS.
-   Node.js LTS.
-   npm.
-   Docker Desktop o Docker Engine per Supabase locale.
-   Supabase CLI.
-   Un account Supabase.
-   Un account Firebase soltanto quando inizierà l'integrazione FCM.

Verifiche:

``` bash
git --version
flutter --version
flutter doctor -v
node --version
npm --version
docker --version
supabase --version
```

La compilazione iOS richiede macOS e Xcode. Da Windows si può sviluppare
e testare Android, ma non generare localmente una build iOS nativa con
Xcode.

## 8.2 Clonare la repository

``` bash
git clone <URL_REPOSITORY>
cd <NOME_REPOSITORY>
```

Creare il primo commit di struttura:

``` bash
git checkout -b chore/bootstrap-monorepo
```

## 8.3 Creare l'app Flutter

Dalla root:

``` bash
mkdir -p apps
cd apps
flutter create --org it.cutrogo --project-name cutrogo_mobile mobile
cd mobile
```

Verificare:

``` bash
flutter pub get
flutter analyze
flutter test
```

Aggiungere le dipendenze iniziali:

``` bash
flutter pub add supabase_flutter
flutter pub add flutter_riverpod
flutter pub add go_router
flutter pub add intl
flutter pub add url_launcher
flutter pub add cached_network_image
```

Aggiungere solo se necessarie:

``` bash
flutter pub add --dev build_runner
flutter pub add --dev json_serializable
flutter pub add --dev freezed
flutter pub add --dev freezed_annotation
```

Le versioni devono essere risolte dal package manager e bloccate nel
`pubspec.lock`.

## 8.4 Creare Next.js Admin

Dalla root:

``` bash
npx create-next-app@latest apps/admin
```

Se il comando interattivo chiede le opzioni, scegliere:

-   TypeScript: sì.
-   ESLint: sì.
-   Tailwind CSS: sì.
-   App Router: sì.
-   `src/` directory: sì.
-   Import alias: `@/*`.

Installare le dipendenze:

``` bash
cd apps/admin
npm install @supabase/supabase-js @supabase/ssr zod
```

Per i form, aggiungere React Hook Form soltanto quando serve:

``` bash
npm install react-hook-form @hookform/resolvers
```

Verificare:

``` bash
npm run lint
npm run build
```

## 8.5 Inizializzare Supabase

Dalla root:

``` bash
supabase init
```

Avviare lo stack locale:

``` bash
supabase start
```

La prima esecuzione può richiedere il download delle immagini Docker.

Verificare i servizi e conservare in modo sicuro le credenziali locali
restituite dalla CLI.

Generare una migration iniziale:

``` bash
supabase migration new initial_schema
```

Inserire nella migration: - Estensioni necessarie. - Enum. - Tabelle. -
Foreign key. - Indici. - Trigger. - RLS. - Policy. - Funzioni SQL
strettamente necessarie.

Applicare le migration:

``` bash
supabase db reset
```

Questo comando ricrea il database locale: non eseguirlo su un database
di produzione.

Generare i tipi TypeScript dal database locale:

``` bash
supabase gen types typescript --local > apps/admin/src/types/database.types.ts
```

Per Dart, mantenere modelli tipizzati nell'app mobile e generare il
codice soltanto se il workflow scelto lo rende ripetibile e
verificabile.

## 8.6 Collegare il progetto Supabase remoto

Creare un progetto Supabase dedicato allo sviluppo/staging e,
successivamente, uno per produzione.

``` bash
supabase login
supabase link --project-ref <PROJECT_REF>
```

Le migration versionate sono la fonte di verità dello schema.

Prima del rilascio, applicare le migration al progetto remoto attraverso
una procedura controllata:

``` bash
supabase db push
```

Verificare sempre il piano delle modifiche e il progetto collegato prima
di eseguire comandi che modificano il database remoto.

Non condividere mai password database, access token o chiavi private nel
repository.

------------------------------------------------------------------------

# 9. Configurazione delle variabili d'ambiente

## 9.1 Flutter

Usare un file locale non versionato, ad esempio:

`apps/mobile/.env`

Valori:

``` env
SUPABASE_URL=https://<PROJECT_REF>.supabase.co
SUPABASE_ANON_KEY=<PUBLISHABLE_OR_ANON_KEY>
```

La chiave pubblica/anon è utilizzabile nel client solo con RLS
correttamente applicata. Non inserire mai `service_role`.

La gestione delle variabili in Flutter deve essere definita in modo
esplicito, ad esempio tramite `--dart-define` o un package dedicato. Per
build ripetibili preferire `--dart-define-from-file` con file locali
esclusi da Git.

Esempio:

``` bash
flutter run --dart-define-from-file=.env.json
```

Il file `.env.json` deve contenere valori JSON validi e rimanere escluso
dal repository.

## 9.2 Next.js

`apps/admin/.env.local`:

``` env
NEXT_PUBLIC_SUPABASE_URL=https://<PROJECT_REF>.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=<PUBLISHABLE_KEY>
```

Non inserire la service role key in variabili `NEXT_PUBLIC_*`.

Se una funzione server richiede privilegi elevati, la chiave segreta
deve rimanere esclusivamente in variabili server-side e il relativo
endpoint deve verificare autenticazione, ruolo, input e autorizzazione.
Preferire RLS e operazioni utente standard quando possibile.

## 9.3 File da ignorare

Aggiungere al `.gitignore`:

``` gitignore
.env
.env.*
!.env.example
.env.local
.env.*.local
*.jks
*.keystore
key.properties
service-account*.json
firebase-adminsdk*.json
.DS_Store
.dart_tool/
.flutter-plugins
.flutter-plugins-dependencies
build/
node_modules/
.next/
coverage/
```

Non ignorare `pubspec.lock` o `package-lock.json`: vanno versionati per
build ripetibili.

Creare file `.env.example` senza valori segreti.

------------------------------------------------------------------------

# 10. Struttura interna dell'app Flutter

Organizzare il codice per feature, separando UI, logica e accesso ai
dati.

``` text
apps/mobile/lib/
├── main.dart
├── bootstrap.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   └── theme/
├── core/
│   ├── config/
│   ├── errors/
│   ├── network/
│   ├── utils/
│   └── widgets/
├── features/
│   ├── home/
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   ├── businesses/
│   ├── events/
│   ├── discover/
│   ├── services/
│   ├── favorites/
│   ├── business_dashboard/      # area riservata ai titolari
│   └── profile/
└── shared/
    ├── models/
    └── providers/
```

Ogni feature può contenere:

-   `data`: repository Supabase, DTO e mapping.
-   `domain`: entità, contratti e casi d'uso quando la complessità li
    giustifica.
-   `presentation`: schermate, widget e provider.

Non introdurre livelli astratti inutili per semplici operazioni CRUD. La
separazione deve migliorare testabilità e manutenzione, non aumentare la
complessità senza beneficio.

## 10.1 Schermate MVP

### Navigazione principale

-   Home.
-   Attività.
-   Eventi.
-   Scopri.
-   Profilo.

### Home

-   Ricerca.
-   Accessi rapidi.
-   Eventi prossimi.
-   Attività in evidenza.
-   Luoghi da scoprire.

### Attività

-   Elenco paginato.
-   Ricerca testuale.
-   Filtro categoria.
-   Dettaglio attività.
-   Contatti e collegamenti esterni.
-   Orari.

### Eventi

-   Elenco.
-   Filtri temporali e categoria.
-   Dettaglio evento.
-   Condivisione.
-   Apertura posizione.

### Scopri

-   Elenco luoghi.
-   Dettaglio luogo.
-   Mappa.
-   Indicazioni stradali.

### Servizi

-   Categorie.
-   Scheda informativa.
-   Fonte.
-   Data verifica.
-   Azioni telefono/sito.

### Profilo e autenticazione

-   Registrazione e login cittadino.
-   Accesso/registrazione con percorso esplicito “Sono un'attività”.
-   Dati personali, preferiti, logout e privacy.
-   Accesso alla dashboard titolare solo quando l'account ha almeno una membership attiva.

### Dashboard titolare (MVP)

-   Onboarding e invio richiesta per associare o creare un'attività.
-   Stato richiesta: in revisione, approvata, respinta o da integrare.
-   Creazione e modifica della propria scheda: descrizione, categoria, indirizzo, contatti, sito, WhatsApp e coordinate.
-   Gestione orari e immagini.
-   Anteprima della scheda pubblica.
-   Indicazione chiara dello stato di pubblicazione e delle modifiche in attesa di revisione.
-   Se un utente gestisce più attività, selezione dell'attività corrente.

La navigazione pubblica non deve richiedere login. La dashboard e le operazioni di modifica richiedono autenticazione e membership autorizzata.

## 10.2 Stato e dati

Usare Riverpod per: - Stato di caricamento. - Stato errore. - Dati
caricati. - Filtri e ricerca. - Sessione utente. - Preferiti.

Le schermate non devono interrogare direttamente Supabase in ogni
widget: usare repository/provider per centralizzare query e mapping.

## 10.3 UX e resilienza

Ogni lista deve prevedere: - Loading state. - Empty state. - Error state
con retry. - Pull to refresh dove appropriato. - Paginazione o
caricamento incrementale. - Immagini con placeholder e fallback.

Prevedere gestione offline limitata: cache delle immagini e
visualizzazione degli ultimi dati disponibili solo se implementata
consapevolmente. Non dichiarare supporto offline completo senza
sincronizzazione e gestione conflitti.

------------------------------------------------------------------------

# 11. Struttura interna di Next.js Admin

``` text
apps/admin/src/
├── app/
│   ├── (auth)/
│   │   └── login/
│   ├── (dashboard)/
│   │   ├── layout.tsx
│   │   ├── page.tsx
│   │   ├── businesses/
│   │   ├── categories/
│   │   ├── events/
│   │   ├── places/
│   │   ├── services/
│   │   └── users/
│   ├── auth/
│   └── api/
├── components/
│   ├── layout/
│   ├── forms/
│   └── ui/
├── features/
│   ├── businesses/
│   ├── events/
│   ├── places/
│   ├── services/
│   └── users/
├── lib/
│   ├── supabase/
│   ├── auth/
│   ├── validation/
│   └── utils/
└── types/
```

## 11.1 Funzioni amministrative MVP

-   Login.
-   Logout.
-   Dashboard sintetica.
-   Elenco attività.
-   Creazione e modifica attività.
-   Gestione categorie.
-   Upload logo e immagini.
-   Pubblicazione/sospensione attività.
-   Coda richieste di creazione/associazione attività inviate dall'app.
-   Approvazione, rifiuto o richiesta integrazioni e gestione delle membership titolare.
-   Elenco eventi.
-   Creazione e modifica eventi.
-   Upload locandine.
-   Gestione luoghi.
-   Gestione servizi.
-   Gestione utenti e ruoli autorizzati.

## 11.2 Regole amministrative

-   Il layout protetto verifica la sessione sul server.
-   Le pagine verificano il ruolo.
-   Le mutation verificano nuovamente autorizzazioni e input.
-   La dashboard Next.js gestisce richieste e membership, ma non è l’unico canale CRUD: i titolari operano anche dalla dashboard Flutter sulle sole attività autorizzate.
-   Le policy RLS restano la protezione definitiva.
-   Le operazioni distruttive richiedono conferma.
-   Le azioni importanti sono registrate dove necessario.
-   Gli errori sono mostrati in modo comprensibile, senza esporre
    dettagli interni del database.

------------------------------------------------------------------------

# 12. Storage e gestione immagini

## 12.1 Convenzione dei percorsi

Esempi:

``` text
business-media/<business-id>/logo.webp
business-media/<business-id>/<image-id>.webp
event-media/<event-id>/cover.webp
place-media/<place-id>/cover.webp
user-avatars/<user-id>/avatar.webp
```

## 12.2 Requisiti

-   Validare MIME type e dimensione.
-   Limitare estensioni ammesse.
-   Ridimensionare/comprimere immagini quando opportuno.
-   Evitare nomi file contenenti dati personali.
-   Rimuovere file orfani dopo cancellazioni controllate.
-   Non fidarsi del solo controllo frontend.
-   Definire policy Storage coerenti con il ruolo.
-   Utilizzare URL pubblici solo per contenuti destinati alla
    pubblicazione.

------------------------------------------------------------------------

# 13. Ricerca e prestazioni

Per il volume iniziale di Cutro è sufficiente partire con query
PostgreSQL ben indicizzate.

Prevedere: - Indici su `status`, `municipality_id`, `category_id`. -
Indici su date eventi. - Ricerca per nome e descrizione. -
Paginazione. - Ordinamenti stabili. - Filtri lato database, non
caricando tutti i record nel client.

Per la ricerca testuale, valutare PostgreSQL Full Text Search o
`pg_trgm` quando la ricerca semplice non è più sufficiente.

Non introdurre un motore esterno di ricerca nell'MVP.

------------------------------------------------------------------------

# 14. Notifiche push FCM --- implementazione futura

FCM è esplicitamente fuori dal perimetro MVP. La sua implementazione
avverrà in una fase successiva.

## 14.1 Architettura prevista

``` mermaid
flowchart LR
    ADMIN[Admin Next.js]
    DB[(Supabase DB)]
    EDGE[Supabase Edge Function / server trusted]
    FCM[Firebase Cloud Messaging]
    APP[Flutter App]
    ADMIN --> DB
    DB --> EDGE
    EDGE --> FCM
    FCM --> APP
```

La funzione server-side dovrà: 1. Verificare che l'evento che genera la
notifica sia autorizzato. 2. Recuperare i destinatari in base alle
preferenze. 3. Recuperare token attivi. 4. Inviare il messaggio tramite
FCM Admin SDK o API HTTP v1. 5. Registrare esito e gestione degli
errori. 6. Disattivare token non più validi.

Non inviare mai credenziali Firebase Admin dall'app mobile o dal
browser.

## 14.2 Preparazione futura

Quando si avvierà la fase FCM: - Creare progetto Firebase. - Registrare
app Android e iOS. - Configurare APNs per iOS. - Integrare FlutterFire e
`firebase_messaging`. - Creare tabella `device_tokens`. - Creare tabella
`notification_preferences`. - Implementare registrazione/rimozione
token. - Implementare consenso e preferenze. - Creare servizio
server-side per l'invio. - Testare foreground, background e app
terminata.

La sola presenza di FCM nel progetto Firebase non equivale a notifiche
funzionanti. L'intero flusso deve essere verificato su dispositivi
reali.

------------------------------------------------------------------------

# 15. Test e qualità

## 15.1 Flutter

-   Unit test repository e servizi.
-   Test provider.
-   Widget test schermate principali.
-   Test navigazione.
-   Test stati loading/error/empty.
-   Test Android su dispositivo reale.
-   Test iOS su simulatore e dispositivo quando disponibile.

Comandi:

``` bash
cd apps/mobile
flutter analyze
flutter test
```

## 15.2 Next.js

-   Lint.
-   Type checking.
-   Test validazione form.
-   Test autenticazione e autorizzazioni.
-   Test CRUD.
-   Test upload.
-   Test pagine protette.

Comandi:

``` bash
cd apps/admin
npm run lint
npx tsc --noEmit
npm run build
```

## 15.3 Database

Testare: - RLS anonimo. - RLS utente autenticato. - Ruolo editor. -
Ruolo amministratore. - Isolamento dei contenuti non pubblicati. -
Upload Storage. - Vincoli e foreign key. - Migrazioni da database vuoto.

## 15.4 Criteri di rilascio

Non rilasciare se: - Sono presenti segreti nel repository. - RLS non è
attiva sulle tabelle esposte. - Un utente non autorizzato può modificare
contenuti. - Le schermate principali usano dati hardcoded al posto del
backend. - Esistono pulsanti che dichiarano funzioni non implementate. -
Build o test essenziali falliscono. - Non esiste una procedura di backup
e ripristino adeguata.

------------------------------------------------------------------------

# 16. CI/CD e ambienti

## 16.1 Ambienti

Prevedere almeno:

  Ambiente     Scopo
  ------------ -----------------
  Local        Sviluppo locale
  Staging      Test integrato
  Production   Utenti reali

Idealmente staging e production devono essere progetti Supabase
distinti.

Non utilizzare dati personali reali in staging senza una base giuridica
e adeguate misure di protezione.

## 16.2 GitHub Actions

Workflow iniziali:

### Mobile

-   Install Flutter.
-   `flutter pub get`.
-   `dart format --set-exit-if-changed`.
-   `flutter analyze`.
-   `flutter test`.

### Admin

-   Setup Node.
-   `npm ci`.
-   Lint.
-   Type check.
-   Build.

### Database

-   Setup Supabase CLI.
-   Avvio Supabase locale o database CI.
-   Applicazione migration.
-   Test SQL/RLS.

I workflow devono utilizzare versioni fissate e secrets GitHub per le
credenziali necessarie. Non stampare secrets nei log.

## 16.3 Deployment

-   Next.js Admin: hosting compatibile con Next.js, ad esempio Vercel o
    un provider Node.js.
-   Supabase: progetto gestito remoto.
-   Flutter: build Android e iOS distribuite tramite canali di test e
    successivamente store.

La scelta dell'hosting web non deve vincolare il backend: Next.js deve
comunicare con Supabase tramite URL e chiavi configurate per ambiente.

------------------------------------------------------------------------

# 17. Roadmap di realizzazione

Le stime sono indicative e dipendono dal numero di sviluppatori, dalla
qualità dei contenuti e dalle decisioni UX.

## Sprint 0 --- Fondazioni

**Obiettivo:** repository pronta e ambienti avviabili.

-   Creazione struttura monorepo.
-   Bootstrap Flutter.
-   Bootstrap Next.js.
-   Supabase locale.
-   Configurazione ambienti.
-   Convenzioni Git.
-   CI iniziale.
-   Documentazione setup.

**Definition of Done:** app Flutter avviabile, admin Next.js avviabile,
Supabase locale operativo e migration iniziale applicabile.

## Sprint 1 --- Database e autenticazione

-   Schema iniziale e membership attività.
-   RLS per cittadini, titolari, editor e amministratori.
-   Auth Supabase e flussi registrazione/login mobile e web.
-   Login admin e protezione dashboard Next.js.
-   Onboarding account titolare e richiesta di associazione/creazione attività.
-   Seed dati di sviluppo.

**Definition of Done:** accessi autorizzati per ciascun profilo; un titolare non può vedere o modificare attività non associate; dati persistenti.

## Sprint 2 --- Directory e dashboard attività

-   CRUD globale attività nel pannello Next.js.
-   Dashboard titolare Flutter e selezione attività associata.
-   Richiesta titolare di creazione/associazione e revisione admin.
-   Modifica dati, orari e immagini dall'app da parte del titolare autorizzato.
-   Categorie, pubblicazione e stato revisione.
-   Lista mobile pubblica, ricerca, filtri e dettaglio attività.

**Definition of Done:** un amministratore può creare e pubblicare un'attività dal web; un titolare verificato può creare/inviare una richiesta e gestire la propria scheda dall'app; nessuno dei due flussi può accedere ad attività non autorizzate.

## Sprint 3 --- Eventi

-   CRUD eventi.
-   Categorie.
-   Locandine.
-   Filtri e ordinamento.
-   Lista e dettaglio mobile.
-   Gestione stato pubblicazione.

**Definition of Done:** eventi creati nel pannello e visibili nell'app
secondo stato e date.

## Sprint 4 --- Territorio e servizi

-   Luoghi di interesse.
-   Mappa.
-   Servizi utili.
-   Fonti e date verifica.
-   Navigazione esterna.

**Definition of Done:** contenuti territoriali gestibili e consultabili.

## Sprint 5 --- Profilo e preferiti

-   Navigazione pubblica utilizzabile senza registrazione o login (già prevista negli sprint precedenti).
-   Registrazione/login cittadino facoltativi per le funzionalità personali.
-   Profilo personale e gestione dei dati dell’account.
-   Preferiti persistenti associati all’account; eventuale migrazione dei preferiti locali dopo il login, se implementata.
-   Logout, eliminazione account e flussi privacy necessari.

**Definition of Done:** funzioni personali persistenti e isolate per
utente.

## Sprint 6 --- Hardening e rilascio MVP

-   Test end-to-end.
-   Test RLS.
-   Verifica performance.
-   Accessibilità.
-   Privacy e termini.
-   Backup.
-   Staging.
-   Distribuzione beta.
-   Correzione bug.

**Definition of Done:** MVP stabile, verificato e pronto alla
distribuzione.

### Stima complessiva

Per un singolo sviluppatore full-stack esperto, una stima preliminare
realistica è 10-16 settimane per un MVP con pannello amministrativo e
app mobile, a condizione che il perimetro resti controllato e i
contenuti siano disponibili.

Con più sviluppatori le attività possono procedere in parallelo, ma
l'integrazione e i test restano necessari.

------------------------------------------------------------------------

# 18. Contenuti e migrazione dal vecchio MyCutro

Non avendo accesso al repository e al database del vecchio progetto, non
è prevista una migrazione tecnica diretta.

Il trasferimento dei contenuti dovrà avvenire soltanto con
autorizzazione e nel rispetto dei diritti applicabili.

Procedura consigliata:

1.  Analizzare manualmente le pagine pubbliche.
2.  Creare un inventario delle attività e degli eventi.
3.  Identificare informazioni mancanti o obsolete.
4.  Contattare le attività per confermare i dati.
5.  Raccogliere fotografie e autorizzazioni.
6.  Inserire i contenuti nel nuovo pannello.
7.  Verificare ogni scheda prima della pubblicazione.

Non copiare automaticamente testi, fotografie, loghi o database del
vecchio sito senza aver verificato i relativi diritti e permessi.

------------------------------------------------------------------------

# 19. Funzionalità future

Queste funzionalità non fanno parte della prima release.

  Funzionalità           Dipendenze principali
  ---------------------- -----------------------------------------------------------
  Offerte e promozioni   Modello commerciale e pannello attività
  Coupon digitali        Identità utente, codici e tracciamento utilizzo
  FCM push               Firebase, token dispositivi, preferenze e servizio server
  CutroGo Card           Regole di adesione e verifica vantaggi
  Prenotazioni           Workflow attività e disponibilità
  Marketplace            Venditori, ordini, pagamenti e aspetti fiscali
  Assistente AI          Fonti curate, retrieval e controlli qualità
  Recensioni             Moderazione, anti-abuso e policy
  Bacheca                Moderazione e segnalazioni
  Multi-comune attivo    Governance e gestione tenant

## 19.1 Regola per l'attivazione delle funzioni future

Una funzionalità futura potrà entrare in sviluppo soltanto quando: -
Esiste un requisito approvato. - È stato definito il flusso utente. - È
stato valutato l'impatto privacy. - Sono noti costi ricorrenti. - Sono
definite autorizzazioni e responsabilità. - È stato stimato il lavoro di
sviluppo e manutenzione.

------------------------------------------------------------------------

# 20. Definition of Done generale

Una funzionalità è considerata completata soltanto se:

1.  È implementata nel client corretto.
2.  Utilizza dati reali del backend.
3.  Ha validazione input.
4.  Gestisce loading, errori e casi vuoti.
5.  Rispetta RLS e autorizzazioni.
6.  È accessibile e utilizzabile su schermi differenti.
7.  Ha test adeguati al rischio.
8.  È documentata.
9.  Non espone segreti.
10. È verificata in staging.

Una schermata graficamente completa ma collegata a dati fittizi non è
una funzionalità completata.

------------------------------------------------------------------------

# 21. Decisioni tecniche da congelare all'avvio

Le seguenti decisioni sono raccomandate per evitare continue variazioni
durante lo sviluppo:

  Decisione               Scelta iniziale
  ----------------------- ---------------------------------------
  Repository              Monorepo GitHub
  Mobile                  Flutter
  Web admin               Next.js App Router
  Linguaggio web          TypeScript
  Backend                 Supabase
  Database                PostgreSQL
  Auth                    Supabase Auth
  Autorizzazioni          RLS + ruoli
  Storage                 Supabase Storage
  Stato Flutter           Riverpod
  Navigazione Flutter     go_router
  Push                    FCM, futuro
  Promozioni              Future
  Marketplace             Future
  Multi-comune            Predisposizione dati, non feature MVP
  Backend Node separato   Non necessario nell'MVP

Le decisioni potranno essere modificate soltanto tramite una breve
Architecture Decision Record (ADR), documentando motivazione,
alternative e conseguenze.

------------------------------------------------------------------------

# 22. Primo obiettivo operativo

Il primo traguardo non è sviluppare tutte le schermate.

È arrivare a questo flusso completo:

Il primo vertical slice deve validare entrambi i canali di gestione: amministrazione web e self-service del titolare da mobile.

**Flusso amministratore:**
1. Un amministratore accede a Next.js.
2. Crea/modifica un'attività, inserisce dati e immagini e la pubblica.
3. Il dato viene salvato in Supabase e compare nella directory Flutter.

**Flusso titolare:**
1. Il titolare si registra/accede dall'app Flutter scegliendo il percorso attività.
2. Invia una richiesta per creare una nuova attività o rivendicarne una esistente.
3. La richiesta viene salvata in Supabase senza concedere privilegi prematuri.
4. L'amministratore verifica e approva la richiesta dal pannello Next.js.
5. La membership diventa attiva e il titolare accede alla propria dashboard mobile.
6. Il titolare aggiorna scheda, orari e immagini; le modifiche seguono lo stato di revisione/pubblicazione definito dalle policy di prodotto.
7. Il cittadino visualizza la scheda pubblicata e può contattare l'attività.

Questo vertical slice dimostra che entrambi i canali di gestione condividono il backend e che i confini di autorizzazione sono effettivi. Successivamente lo stesso modello verrà applicato a eventi, luoghi e servizi.

**Obiettivo finale:** CutroGo deve essere una piattaforma mobile e
web funzionante, indipendente dal vecchio prodotto, sicura, documentata
e pronta a crescere senza dover essere riscritta.
