# Piano di design — App eventi & attività

> Documento di pianificazione layout e UX per un'app mobile di visualizzazione eventi e attività, ragionato da prospettiva senior frontend developer.

---

## 1. Principi guida

**Mobile-first, thumb-friendly.**
Tutte le azioni primarie entro 72px dal bordo inferiore. Niente tap zone sotto i 44px. Navigazione a massimo 4 voci nella bottom tab bar.

**Progressive disclosure.**
La home mostra solo l'essenziale: titolo, data, luogo, immagine. I dettagli arrivano al tap. Niente info dumping in apertura.

**Gestalt immediata.**
L'utente capisce il tipo di evento (sport, musica, lavoro, sociale) prima ancora di leggere, grazie a colore e icona di categoria.

**Feedback istantaneo.**
Skeleton loader invece di spinner. Ottimistic UI per i salvataggi (l'azione appare completata subito, si annulla solo in caso di errore).

---

## 2. Architettura della navigazione

### Bottom Tab Bar (4 voci)

```
[ Home ]  [ Esplora ]  [ Calendario ]  [ Profilo ]
```

### Schermate principali

| Tab | Contenuto | Funzioni chiave |
|---|---|---|
| **Home** | Feed eventi personalizzato | Salvati, suggeriti, filtri rapidi |
| **Esplora** | Ricerca + filtri avanzati | Categoria, data, distanza, prezzo |
| **Calendario** | Vista mese / settimana | Dot-indicator per categoria, agenda sottostante |
| **Profilo** | I miei eventi, impostazioni | RSVP confermati, eventi creati |

### Flusso principale

```
Home / Esplora
    └─→ Dettaglio evento
            ├─→ RSVP / Ticket
            │       └─→ Conferma + "Aggiungi al calendario"
            └─→ Salva (bookmark)

Profilo
    └─→ FAB (+) → Crea evento (form multi-step)
                        └─→ Notifiche promemoria
```

---

## 3. Layout delle schermate

### 3.1 Home

```
┌─────────────────────────────┐
│  🔍  Cerca eventi vicino a te…    │
├─────────────────────────────┤
│  [Tutti] [Musica] [Sport] [Arte] → │  ← chip scrollabili
├─────────────────────────────┤
│  Oggi                            │
│  ┌───────────────────────┐       │
│  │ 🎵 Jazz sotto le stelle│       │  ← EventCard vertical
│  │ Oggi 21:00 · Piazza…  │       │
│  └───────────────────────┘       │
│  ┌───────────────────────┐       │
│  │ ⚽ Torneo 5vs5         │       │
│  │ Oggi 18:30 · Campo…   │       │
│  └───────────────────────┘       │
├─────────────────────────────┤
│  🏠      🔍      📅      👤  │  ← bottom nav
└─────────────────────────────┘
```

**Comportamento scroll:** la search bar e i chip categoria diventano sticky dopo il primo scroll di 60px.

### 3.2 Dettaglio evento

```
┌─────────────────────────────┐
│  ← Indietro          🔖 Salva│
│ ┌─────────────────────────┐ │
│ │   [Hero image / cover]  │ │  ← aspect ratio 16:9
│ └─────────────────────────┘ │
│  🎵 Musica                  │  ← chip categoria
│  Jazz sotto le stelle        │  ← titolo h1
│                              │
│  📅  Ven 6 dic · 21:00–23:30 │
│  📍  Piazza Ferrarese, Bari  │
│  👥  48 partecipano · 12 posti│
│                              │
│  ┌─────────────────────────┐ │
│  │       [Mini mappa]      │ │  ← tap → apre Maps
│  └─────────────────────────┘ │
│                              │
│  Descrizione…                │
│                              │
│  [  Partecipa — Gratuito  ] │  ← CTA sticky in fondo
└─────────────────────────────┘
```

### 3.3 Esplora

```
┌─────────────────────────────┐
│  🔍 Cerca…         [⚙ Filtri]│
├─────────────────────────────┤
│  [Questa settimana ×] [Gratis]│  ← filtri attivi rimuovibili
│  24 risultati trovati        │
├─────────────────────────────┤
│  🎨 Workshop pittura         │  ← EventCard horizontal
│     Sab 7 dic · gratuito   › │
│  🏃 Corsa del Lungomare      │
│     Dom 8 dic · 7:00       › │
│  …                           │
└─────────────────────────────┘
```

**Filtri disponibili:** categoria, data (oggi / questa settimana / weekend / scegli), distanza (1 / 5 / 10 / 20 km), prezzo (gratuito / a pagamento), ora del giorno.

### 3.4 Calendario

```
┌─────────────────────────────┐
│  ‹  Dicembre 2026  ›         │
│  L  M  M  G  V  S  D        │
│  1  2  3  4  5  6  7        │
│        ·     ●● ·           │  ← dot colorati per categoria
│  8  9  10 11 12 13 14       │
│  …                           │
├─────────────────────────────┤
│  2 dic — eventi del giorno   │
│  │ Meetup UX Bari            │  ← barra colorata sinistra
│  │ 19:00 – 21:00             │
│  │ Jazz sotto le stelle      │
│  │ 21:00 – 23:30             │
└─────────────────────────────┘
```

**Toggle vista:** pill switch tra "Mese" e "Settimana" in alto a destra. La vista settimana mostra blocchi orari sovrapposti come Google Calendar.

---

## 4. Sistema di design

### Tipografia

| Ruolo | Dimensione | Peso |
|---|---|---|
| Titolo evento (h1) | 24px | 600 |
| Sezione / label (h2) | 15px | 500 |
| Body | 15px | 400 |
| Meta (data, luogo) | 12px | 400 |
| Caption / badge | 11px | 500 |

Typeface consigliato: **Inter** (open source, ottimo rendering mobile) o SF Pro su iOS nativo.

### Palette colori per categoria

| Categoria | Colore primario | Uso |
|---|---|---|
| Musica | `#7C3AED` viola | Card accent, chip, dot |
| Sport | `#059669` verde | Card accent, chip, dot |
| Arte & cultura | `#D97706` ambra | Card accent, chip, dot |
| Food & drink | `#E11D48` corallo | Card accent, chip, dot |
| Tech & business | `#2563EB` blu | Card accent, chip, dot |
| Altro | `#6B7280` grigio | Card accent, chip, dot |

> Il colore di categoria è sempre lo stesso indipendentemente dal tema (chiaro/scuro) — è un'identità semantica, non decorativa.

### Colori di sistema

```css
/* Superfici */
--surface-bg:        #FFFFFF / #111111
--surface-card:      #F9FAFB / #1C1C1E
--surface-elevated:  #FFFFFF / #2C2C2E

/* Testo */
--text-primary:      #111827 / #F9FAFB
--text-secondary:    #6B7280 / #9CA3AF
--text-muted:        #9CA3AF / #6B7280

/* Bordi */
--border-default:    rgba(0,0,0,0.08) / rgba(255,255,255,0.08)
--border-strong:     rgba(0,0,0,0.16) / rgba(255,255,255,0.16)
```

### Spaziatura (8pt grid)

```
4px   micro gap (es. icona + testo)
8px   gap interno componente
12px  gap tra elementi nella stessa sezione
16px  padding card
24px  margine sezione
32px  spazio tra sezioni maggiori
```

### Componenti riutilizzabili

**`EventCard`** — due varianti:
- `vertical` (home hero, griglia 1 col): immagine 16:9 + titolo + meta
- `horizontal` (lista esplora): thumbnail 48×48 + titolo + meta + chevron

**`CategoryChip`** — pill con colore categoria, stato attivo/inattivo, count badge opzionale.

**`DateBadge`** — componente autonomo con giorno (numero grande) + mese (label piccola sopra). Usato nelle liste agenda.

**`PresencePill`** — "👥 48 partecipano" con avatar stack (max 3 + count). Tap → lista partecipanti.

**`MapPreview`** — tile statica (Mapbox Static API o Google Static Maps), 100% width, altezza fissa 140px, tap → deeplink a Maps.

**`SkeletonCard`** — shimmer placeholder per EventCard durante il caricamento. Stesse dimensioni della card reale.

---

## 5. Accessibilità (WCAG AA)

- **Contrasto:** minimo 4.5:1 per testo body, 3:1 per elementi grafici e testo grande
- **Tap target:** tutti ≥ 44×44px, tap zone estesa oltre il bordo visivo con padding invisibile
- **Labels:** ogni `EventCard` ha `accessibilityLabel` completo — es. *"Jazz sotto le stelle, venerdì 6 dicembre ore 21, Piazza Ferrarese, gratuito, 48 partecipanti"*
- **Reduced motion:** tutte le animazioni (skeleton shimmer, transizioni card) rispettano `prefers-reduced-motion: reduce`
- **Colore non esclusivo:** il tipo di categoria è sempre comunicato anche dal testo/icona, mai solo dal colore

---

## 6. Pattern UX da app esistenti

| Pattern | Fonte | Adattamento consigliato |
|---|---|---|
| Chip categoria scrollabili | Eventbrite, Google Maps | Sticky sotto la search bar |
| Dot sul calendario per eventi | Apple Calendar | Colori per categoria, max 3 dot per giorno |
| Hero image card con gradiente | Partiful | Cover evento + overlay trasparente per leggibilità |
| Lista agenda sotto il calendario | Fantastical | Scorrimento verticale continuo, sticky date header |
| Contatore partecipanti | Facebook Events | Numerico se no social login, avatar stack se sì |
| Swipe-to-save | Tinder, Gmail | Swipe right sulla card = salva, left = ignora |
| FAB contestuale | Google Maps | FAB "+" in basso a destra solo nelle tab Home/Esplora |

---

## 7. Roadmap di sviluppo

### Sprint 1 — MVP navigabile
- Home feed + filtri categoria
- Schermata dettaglio evento
- Calendario base con dot-indicator
- Bottom tab bar con navigazione

### Sprint 2 — Engagement
- RSVP / salvataggio evento
- Notifiche push (promemoria 1h prima)
- Ricerca full-text con filtri avanzati
- Schermata profilo ("i miei eventi")

### Sprint 3 — Creazione e social
- Form creazione evento multi-step
- Condivisione via link / QR code
- Contatore partecipanti in real-time
- Dark mode completa
- Mappa interattiva nella schermata Esplora

---

## 8. Note tecniche per l'implementazione

**Stack consigliato (cross-platform):**
React Native + Expo — permette di condividere ~85% del codice tra iOS e Android mantenendo performance native per animazioni e gesture.

**Librerie chiave:**
- `react-navigation` — bottom tabs + stack navigator
- `react-native-maps` — mappa interattiva ed anteprima statica
- `@shopify/flash-list` — lista ad alte performance per il feed
- `react-native-reanimated` — animazioni fluide a 60fps
- `react-native-calendars` — base per la schermata calendario

**Gestione stato:**
- Zustand per stato locale UI (filtri attivi, tab selezionata)
- TanStack Query per fetching e caching dati eventi

**Performance:**
- Immagini: sempre con `width`/`height` espliciti per evitare layout shift; lazy loading + blurhash placeholder
- Liste: windowing con FlashList, niente FlatList per feed lunghi
- Navigazione: lazy loading delle tab non attive al primo render
