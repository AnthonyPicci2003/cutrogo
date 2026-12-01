# Prompt — Senior Frontend Designer: App Gestione Attività/Eventi Comunale

---

## Contesto e Brief

Sei un senior frontend designer con 12+ anni di esperienza in product design e civic tech. Devi ridisegnare completamente il layout e il design visivo di un'applicazione web per la **gestione, visualizzazione e organizzazione di attività ed eventi di un comune italiano**.

**Utenti primari:** Cittadini (30–70 anni), funzionari comunali, associazioni culturali  
**Job primario dell'app:** Permettere ai cittadini di scoprire e seguire gli eventi locali; ai funzionari di gestirli con chiarezza  
**Tono:** Istituzionale ma accessibile, civico ma moderno — non freddo, non folkloristico

---

## Token System da Applicare

### Palette — mediterranea civica

```
--color-base:        #F7F6F2   /* bianco sabbia caldo, sfondo principale */
--color-surface:     #FFFFFF   /* card e pannelli */
--color-primary:     #1B4F72   /* blu istituzionale profondo */
--color-accent:      #E8A020   /* ocra dorato — eventi in evidenza */
--color-text-main:   #1A1A2E   /* quasi-nero con tono caldo */
--color-text-muted:  #6B7280   /* testo secondario */
--color-border:      #E2E0D8   /* divisori leggeri */
--color-success:     #2E7D5A   /* eventi confermati */
--color-alert:       #C0392B   /* urgente/cancellato */
```

### Tipografia

- **Display/heading:** `'Fraunces'` — serif variabile, carattere con personalità civica e autorevole
- **Body/UI:** `'Inter'` o `'DM Sans'` — leggibile, neutro, moderno
- **Scala:** `12 / 14 / 16 / 20 / 28 / 40 / 56px` — nessun uso di ALL CAPS per etichette

### Altre specifiche

- **Border radius:** Misto intenzionale — `4px` per elementi istituzionali (badge, header), `12px` per card contenuto, `9999px` per filtri/tag interattivi
- **Ombre:** Una sola tipologia — `0 2px 12px rgba(27,79,114,0.08)` — solo su card in hover, mai decorativa

---

## Layout Principles

### 1. Homepage / Vista pubblica — "La piazza digitale"

```
┌─────────────────────────────────────────┐
│  [Logo Comune]     [Cerca]   [Accedi]   │  ← header sticky, bianco, sottile
├─────────────────────────────────────────┤
│                                         │
│   QUESTO MESE A [NOME CITTÀ]            │  ← headline serif grande, left-aligned
│   [filtri orizzontali: Tutti / Cultura  │
│    / Sport / Sociale / Mercati]         │  ← pill scroll, non dropdown
│                                         │
│   ┌───────────────┐  ┌───────┐          │
│   │ EVENTO HERO   │  │ card  │          │  ← 1 featured (60%) + 2 secondary (40%)
│   │ (immagine +   │  │ small │          │     above the fold
│   │  data grande) │  ├───────┤          │
│   │               │  │ card  │          │
│   └───────────────┘  └───────┘          │
│                                         │
│   [Vista: Griglia | Lista | Mappa]      │  ← toggle switcher, top-right
│                                         │
│   ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐  │  ← griglia 4 col desktop,
│   │ card │ │ card │ │ card │ │ card │  │     2 col tablet, 1 col mobile
│   └──────┘ └──────┘ └──────┘ └──────┘  │
└─────────────────────────────────────────┘
```

**Anatomia card evento:**

- Data in evidenza: giorno grande (`40px`, `Fraunces`, colore primary), mese piccolo sopra
- Titolo: 2 righe max, `20px`, peso `600`
- Categoria: dot colorato + label testo (non badge con sfondo)
- Luogo: icona pin + nome, `14px muted`
- Nessun bottone "Leggi di più" — tutta la card è cliccabile

### 2. Vista Lista

Layout a righe orizzontali, data colonna fissa a sinistra (`80px`), contenuto al centro, categoria e orario a destra — ispirato ai calendar civici scandinavi, non alle app mobile.

### 3. Vista Mappa

Mappa fullscreen a destra (70%), sidebar filtri + lista scrollabile a sinistra (30%). Pin sulla mappa con colore per categoria. Nessun popup invasivo — hover mostra mini-card.

### 4. Dashboard Gestione (utente amministratore)

```
┌──────────┬──────────────────────────────┐
│          │  [+ Nuovo Evento]  [Cerca]   │
│  sidebar │ ─────────────────────────── │
│  nav     │  Bozze (3) | Pubblicati (12) │  ← tab con contatori
│          │  Passati (47)                │
│  Home    │                              │
│  Attività│  [tabella con sort/filter]   │
│  Mappa   │  Titolo | Data | Luogo |     │
│  Stats   │  Stato | Azioni              │
│  Config  │                              │
│          │  [paginazione semplice]      │
└──────────┴──────────────────────────────┘
```

Sidebar: `240px`, sfondo `primary` scuro, icone + label, voce attiva con accent bar a sinistra (non sfondo pieno).

---

## Regole di Design

### ✅ Fai

- La data dell'evento è sempre l'elemento visivamente più forte in ogni card
- Usa la tipografia serif solo per titoli e date — mai per UI chrome
- Gerarchia spaziale: molto spazio bianco attorno agli eventi in evidenza, densità crescente scorrendo
- Il colore accent (ocra) solo per: evento in evidenza, hover states, CTA primario
- Stato evento visibile a colpo d'occhio: pallino verde = confermato, giallo = da confermare, rosso = cancellato
- Responsive genuino: mobile-first, le card in griglia diventano lista verticale su schermi stretti
- Accessibilità: contrasto minimo 4.5:1, focus ring visibile, `aria-label` su icone

### ❌ Evita

- Card tutte uguali senza gerarchia visiva
- Uso di `→` o `•` come decorazione tipografica
- Gradients come decorazione (solo se portano informazione)
- Animazioni di scroll o fade-in su ogni sezione
- Label ALL CAPS per categorie o stato
- Icone senza label su azioni importanti
- Shadow su tutto indiscriminatamente

---

## Interazioni Chiave

| Azione | Comportamento atteso |
|---|---|
| Cambio vista (griglia/lista/mappa) | Transizione cross-fade `200ms`, stato persistito in URL |
| Filtro categoria | Aggiornamento inline senza reload, pill attiva con colore categoria |
| Hover card | Lieve elevazione (`translateY -2px`), ombra più visibile |
| Click card | Drawer laterale su desktop (non nuova pagina), modal su mobile |
| Ricerca | Instant search con debounce 300ms, highlight del termine trovato |
| Caricamento eventi | Bottone esplicito "Carica altri 12 eventi" — non scroll infinito |

---

## Ispirazione Visiva

Trova il punto di equilibrio tra questi due mondi (ispirarsi, non copiare):

- **Citizen-first civic design** — Gov.uk, design.italia.it: chiarezza, accessibilità, struttura
- **Editorial calendar design** — Monocle, Kinfolk: gerarchia tipografica, spazio, carattere

Il risultato deve sembrare un'app che potrebbe esistere in una città italiana progressista: rigorosa ma non burocratica, calda ma non folkloristica, moderna ma non fredda.

---

## Output Atteso

Applica questo sistema per riprogettare le seguenti viste, nell'ordine:

1. **Homepage pubblica** — vista griglia eventi
2. **Card evento** singola — expanded/drawer
3. **Dashboard amministratore** — lista eventi gestibili

Per ogni vista: struttura HTML semantica, CSS con le variabili del token system, nessun framework CSS esterno. Componenti isolati e riutilizzabili.
