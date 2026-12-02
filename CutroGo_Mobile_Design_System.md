# CutroGo — Design System e Redesign Layout Mobile

**Versione:** 1.0  
**Data:** 2 dicembre 2026  
**Ambito:** App Flutter (Android e iOS)  
**Riferimento architetturale:** CutroGo_Pianificazione_Tecnica.md, CutroGo_Piano_Completamento.md

---

## Indice

1. [Principi di design](#1-principi-di-design)
2. [Sistema dei temi — Chiaro e Scuro](#2-sistema-dei-temi--chiaro-e-scuro)
3. [Tipografia](#3-tipografia)
4. [Spaziatura e griglie](#4-spaziatura-e-griglie)
5. [Componenti base](#5-componenti-base)
6. [Navigazione principale](#6-navigazione-principale)
7. [Schermate MVP — Layout dettagliato](#7-schermate-mvp--layout-dettagliato)
8. [Preferenza tema nel Profilo](#8-preferenza-tema-nel-profilo)
9. [Accessibilità](#9-accessibilità)
10. [Implementazione Flutter](#10-implementazione-flutter)

---

## 1. Principi di design

L'app CutroGo si rivolge a cittadini e visitatori di Cutro. L'esperienza deve essere:

- **Pulita:** ogni schermata ha un solo obiettivo principale; nessun elemento decorativo senza funzione.
- **Intuitiva:** le azioni più frequenti sono raggiungibili con un gesto o meno di due tap.
- **Coerente:** stessi pattern visivi e comportamentali in ogni sezione.
- **Accessibile:** testo leggibile, contrasti adeguati, aree di tocco generose.
- **Affidabile:** stati di caricamento, errore e vuoto sempre presenti e comprensibili.

### 1.1 Gerarchia visiva

Ogni schermata rispetta tre livelli:

| Livello | Ruolo | Esempio |
|---|---|---|
| **Primario** | Contenuto principale | Titolo dell'attività, nome dell'evento |
| **Secondario** | Informazioni di supporto | Categoria, orario, indirizzo |
| **Terziario** | Azioni e metadati | Pulsanti, etichette di stato, link |

---

## 2. Sistema dei temi — Chiaro e Scuro

Il tema è scelto dall'utente nel proprio profilo (vedi §8). Il valore viene salvato in `profiles.theme_preference` e ripristinato ad ogni avvio.

### 2.1 Palette colori

```dart
// lib/app/theme/app_colors.dart

class AppColors {
  // Brand
  static const Color brand        = Color(0xFF1A6B3C); // verde Cutro
  static const Color brandLight   = Color(0xFF2E8B57);
  static const Color brandAccent  = Color(0xFFE8F5EC);

  // Semantici
  static const Color success      = Color(0xFF2E7D32);
  static const Color warning      = Color(0xFFF57C00);
  static const Color error        = Color(0xFFC62828);
  static const Color info         = Color(0xFF0277BD);

  // Neutrali (usati per costruire i temi)
  static const Color grey50       = Color(0xFFFAFAFA);
  static const Color grey100      = Color(0xFFF5F5F5);
  static const Color grey200      = Color(0xFFEEEEEE);
  static const Color grey400      = Color(0xFFBDBDBD);
  static const Color grey600      = Color(0xFF757575);
  static const Color grey800      = Color(0xFF424242);
  static const Color grey900      = Color(0xFF212121);
}
```

### 2.2 Token semantici per tema

Ogni colore nell'UI non usa mai i valori hex direttamente ma fa riferimento ai token semantici del `ThemeData`.

| Token Flutter | Tema chiaro | Tema scuro | Utilizzo |
|---|---|---|---|
| `colorScheme.primary` | `brand #1A6B3C` | `brandLight #2E8B57` | Pulsanti primari, icone attive, link |
| `colorScheme.surface` | `grey50 #FAFAFA` | `#1C1C1E` | Card, fogli modali |
| `colorScheme.background` (→ `scaffoldBackgroundColor`) | `white #FFFFFF` | `#121212` | Sfondo pagine |
| `colorScheme.onSurface` | `grey900 #212121` | `#F5F5F5` | Testo principale |
| `colorScheme.onSurfaceVariant` | `grey600 #757575` | `#ABABAB` | Testo secondario, hint |
| `colorScheme.outline` | `grey200 #EEEEEE` | `#2C2C2E` | Divisori, bordi card |
| `colorScheme.error` | `error #C62828` | `#EF9A9A` | Messaggi di errore |
| `colorScheme.primaryContainer` | `brandAccent #E8F5EC` | `#0D2F1A` | Chip attivi, badge categoria |
| `AppBar.backgroundColor` | `white #FFFFFF` | `#1C1C1E` | Barra superiore |
| `BottomNavigationBar.backgroundColor` | `white #FFFFFF` | `#1C1C1E` | Barra inferiore |

### 2.3 Definizione ThemeData in Flutter

```dart
// lib/app/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'app_colors.dart';

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    brightness: Brightness.light,
  ).copyWith(
    surface:          AppColors.grey50,
    onSurface:        AppColors.grey900,
    onSurfaceVariant: AppColors.grey600,
    outline:          AppColors.grey200,
    primaryContainer: AppColors.brandAccent,
  ),
  scaffoldBackgroundColor: Colors.white,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: AppColors.grey900,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppColors.grey900,
    ),
  ),
  cardTheme: CardTheme(
    color: AppColors.grey50,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.grey200),
    ),
    margin: EdgeInsets.zero,
  ),
  // ... altri token
);

final ThemeData darkTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    brightness: Brightness.dark,
  ).copyWith(
    surface:          const Color(0xFF1C1C1E),
    onSurface:        const Color(0xFFF5F5F5),
    onSurfaceVariant: const Color(0xFFABABAB),
    outline:          const Color(0xFF2C2C2E),
    primaryContainer: const Color(0xFF0D2F1A),
  ),
  scaffoldBackgroundColor: const Color(0xFF121212),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF1C1C1E),
    foregroundColor: Color(0xFFF5F5F5),
    elevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontFamily: 'Inter',
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: Color(0xFFF5F5F5),
    ),
  ),
  cardTheme: CardTheme(
    color: const Color(0xFF1C1C1E),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0xFF2C2C2E)),
    ),
    margin: EdgeInsets.zero,
  ),
  // ... altri token
);
```

### 2.4 Applicazione del tema

```dart
// lib/app/app.dart

class CutroGoApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themePreference = ref.watch(themePreferenceProvider);

    return MaterialApp.router(
      title: 'CutroGo',
      theme:      lightTheme,
      darkTheme:  darkTheme,
      themeMode:  switch (themePreference) {
        ThemePreference.light  => ThemeMode.light,
        ThemePreference.dark   => ThemeMode.dark,
        ThemePreference.system => ThemeMode.system,
      },
      routerConfig: router,
    );
  }
}
```

---

## 3. Tipografia

Font principale: **Inter** (Google Fonts, licenza SIL OFL).  
Font alternativo di sistema: `SF Pro` su iOS, `Roboto` su Android.

```dart
// lib/app/theme/app_text_styles.dart

class AppTextStyles {
  // Display
  static const displayLarge  = TextStyle(fontFamily: 'Inter', fontSize: 28, fontWeight: FontWeight.w700, height: 1.2);
  static const displayMedium = TextStyle(fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.w700, height: 1.25);

  // Headlines
  static const headlineLarge  = TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600, height: 1.3);
  static const headlineMedium = TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, height: 1.3);
  static const headlineSmall  = TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, height: 1.4);

  // Body
  static const bodyLarge  = TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w400, height: 1.5);
  static const bodyMedium = TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);
  static const bodySmall  = TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w400, height: 1.5);

  // Label
  static const labelLarge  = TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, height: 1.4);
  static const labelMedium = TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w500, height: 1.4, letterSpacing: 0.5);
  static const labelSmall  = TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, height: 1.4, letterSpacing: 0.4);

  // Caption / hint
  static const caption = TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, height: 1.4);
}
```

**Regola:** ogni testo nell'app usa uno di questi stili; nessun `fontSize` hardcoded nei widget.

---

## 4. Spaziatura e griglie

Sistema a multipli di **4 dp**.

```dart
// lib/app/theme/app_spacing.dart

class AppSpacing {
  static const double xs   =  4.0;
  static const double sm   =  8.0;
  static const double md   = 12.0;
  static const double lg   = 16.0;
  static const double xl   = 20.0;
  static const double xxl  = 24.0;
  static const double xxxl = 32.0;
  static const double huge = 48.0;

  // Margini pagina
  static const EdgeInsets pagePadding = EdgeInsets.symmetric(horizontal: 16.0);
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);

  // Raggio bordi
  static const double radiusSm  =  8.0;
  static const double radiusMd  = 12.0;
  static const double radiusLg  = 16.0;
  static const double radiusFull = 100.0; // pillola
}
```

### 4.1 Griglia

- **Margini laterali:** 16 dp su entrambi i lati.
- **Gap tra card in lista:** 12 dp verticale.
- **Gap tra sezioni in home:** 24 dp verticale.
- **Intestazione sezione → primo elemento:** 12 dp.

---

## 5. Componenti base

### 5.1 Card contenuto

Usata per attività, eventi, luoghi nella lista.

```
┌─────────────────────────────────────────┐
│  [Immagine 80×80 dp, radius 10]  Titolo │
│                                  Cat.   │
│                                  Info   │
│                            [tag stato]  │
└─────────────────────────────────────────┘
```

- Sfondo: `colorScheme.surface`
- Bordo: 1 dp `colorScheme.outline`
- Raggio: 12 dp
- Padding interno: 12 dp
- Ombra: nessuna (evitata per coerenza con tema scuro)
- Immagine: `CachedNetworkImage` con placeholder a colore solido `grey200`

### 5.2 Card dettaglio (hero)

Usata nelle schermate di dettaglio in cima.

```
┌─────────────────────────────────────────┐
│                                         │
│         [Immagine full-width            │
│          aspect ratio 16:9              │
│          radius 0 se a bordo schermo]   │
│                                         │
│  Titolo (headlineLarge)                 │
│  Sottotitolo / Categoria (bodyMedium)   │
│  ─────────────────────────────────────  │
│  [Chip info rapida]  [Chip info rapida] │
└─────────────────────────────────────────┘
```

### 5.3 Chip / badge

```dart
// Chip categoria
Chip(
  label: Text(categoria, style: AppTextStyles.labelSmall),
  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
  labelStyle: TextStyle(color: Theme.of(context).colorScheme.primary),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  side: BorderSide.none,
  shape: const StadiumBorder(),
)
```

**Varianti badge di stato:**

| Stato | Colore sfondo | Colore testo |
|---|---|---|
| Pubblicato | `success` al 15% | `success` |
| In revisione | `warning` al 15% | `warning` |
| Bozza | `grey200` | `grey600` |
| Respinta | `error` al 15% | `error` |
| Annullato | `grey200` | `grey600` |

### 5.4 Pulsanti

**Primario** (azione principale per schermata):

```dart
FilledButton(
  onPressed: onTap,
  style: FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(52),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  child: Text(label, style: AppTextStyles.labelLarge),
)
```

**Secondario / outline:**

```dart
OutlinedButton(
  onPressed: onTap,
  style: OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(52),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    side: BorderSide(color: Theme.of(context).colorScheme.primary),
  ),
  child: Text(label),
)
```

**Ghost / testo:** usato per azioni terziarie (es. "Annulla").

### 5.5 Campo di ricerca

```
┌─────────────────────────────────────────┐
│ 🔍  Cerca attività, luoghi...           │
└─────────────────────────────────────────┘
```

- Sfondo: `colorScheme.surface`
- Bordo: 1 dp `colorScheme.outline`
- Raggio: `radiusFull` (pillola)
- Icona: `Icons.search_rounded`, colore `onSurfaceVariant`
- Testo placeholder: colore `onSurfaceVariant`
- Nessuna ombra
- Altezza: 48 dp

### 5.6 Stati lista

Ogni lista deve implementare sempre tutti e quattro gli stati:

```dart
// Loading
Center(child: CircularProgressIndicator.adaptive())

// Error
Column(children: [
  Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
  const SizedBox(height: 12),
  Text(messaggioErrore, style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
  const SizedBox(height: 16),
  FilledButton.tonal(onPressed: retry, child: const Text('Riprova')),
])

// Empty
Column(children: [
  Icon(iconaSezione, size: 48, color: colorScheme.onSurfaceVariant),
  const SizedBox(height: 12),
  Text('Nessun risultato', style: AppTextStyles.headlineSmall),
  const SizedBox(height: 4),
  Text(messaggioContestuale, style: AppTextStyles.bodyMedium,
       textAlign: TextAlign.center, style: TextStyle(color: colorScheme.onSurfaceVariant)),
])

// Content: ListView.separated con RefreshIndicator
```

### 5.7 App Bar

- **Standard:** titolo a sinistra, eventuale azione a destra (es. filtro, preferito).
- **Back:** `leading` con `BackButton()` automatico di `go_router`.
- **Trasparente su hero:** quando la schermata inizia con un'immagine hero, l'AppBar è trasparente con icone in bianco e ombra leggera.
- Nessuna ombra in modalità standard. Divisore sottile (`Divider` 1 dp) solo dove necessario per separare la barra dal contenuto scrollabile.

### 5.8 Bottom Sheet

Usato per filtri e azioni contestuali. Raggio in alto: 20 dp. Handle visivo in cima. Padding interno: 24 dp.

---

## 6. Navigazione principale

### 6.1 Bottom Navigation Bar

Cinque voci fisse, sempre visibili.

```
┌────────────────────────────────────────────────────┐
│  🏠 Home  │  🏪 Attività  │  📅 Eventi  │  🗺 Scopri  │  👤 Profilo  │
└────────────────────────────────────────────────────┘
```

| Voce | Icona | Route |
|---|---|---|
| Home | `Icons.home_rounded` / `Icons.home_outlined` | `/` |
| Attività | `Icons.store_rounded` / `Icons.store_outlined` | `/businesses` |
| Eventi | `Icons.event_rounded` / `Icons.event_outlined` | `/events` |
| Scopri | `Icons.explore_rounded` / `Icons.explore_outlined` | `/discover` |
| Profilo | `Icons.person_rounded` / `Icons.person_outlined` | `/profile` |

**Regole:**

- Icona filled quando la voce è attiva, outlined altrimenti.
- Label sempre visibile.
- Badge numerico sopra l'icona solo se necessario (es. richieste pendenti per titolari).
- Colore voce attiva: `colorScheme.primary`.
- Sfondo: `colorScheme.surface` con bordo superiore `colorScheme.outline` (1 dp).
- Safe area bottom rispettata su tutti i dispositivi.

---

## 7. Schermate MVP — Layout dettagliato

### 7.1 Home

**Obiettivo:** orientare rapidamente l'utente, mostrare contenuti in evidenza.

```
AppBar
  Logo CutroGo (32 dp)                    [icona ricerca]

──────────────────────────────────────────
ScrollView (vertical)
  
  [Campo ricerca globale — full width]        ← 16 dp margini
  
  ── Sezione: Prossimi eventi ────────────    ← label "Sezione" = headlineSmall
  HorizontalScrollView (card eventi orizzontali 200×260 dp)
  
  ── Sezione: Attività in evidenza ───────
  ListView verticale (card attività, max 4 voci)
  [Pulsante "Vedi tutte le attività" — outline, full width]
  
  ── Sezione: Scopri Cutro ───────────────
  GridView 2 colonne (card luoghi, ratio 1:1 con overlay testo)
  [Pulsante "Vedi tutti i luoghi" — testo]
  
  ── Sezione: Servizi utili ──────────────
  ListView verticale (card servizi compact, max 3 voci)
  [Pulsante "Vedi tutti i servizi" — testo]

Bottom Navigation Bar
```

**Card evento orizzontale (home):**

```
┌──────────────────────┐
│  [Immagine 200×120]  │
│                      │
│  Titolo evento       │
│  📅 Data             │
│  📍 Luogo            │
└──────────────────────┘
```

**Card luogo (griglia scopri):**

```
┌─────────────────┐
│                 │
│  [Immagine con  │
│   gradient      │
│   overlay]      │
│                 │
│  Titolo         │
└─────────────────┘
```

---

### 7.2 Lista Attività

```
AppBar
  "Attività"                              [icona filtro]

──────────────────────────────────────────
  [Campo ricerca — full width]
  [ScrollView orizzontale: chip categorie]
    [Tutte] [Ristoranti] [Negozi] ...

──────────────────────────────────────────
ListView.separated
  [Card attività]
  [Card attività]
  ...
  [Indicatore caricamento prossima pagina]

Bottom Navigation Bar
```

**Card attività (lista):**

```
┌─────────────────────────────────────────────────────┐
│  [Logo 64×64  │  Nome attività (headlineSmall)       │
│   radius 10]  │  [Chip categoria]                    │
│               │  📍 Via Roma, 12                     │
│               │                   [cuore preferito] │
└─────────────────────────────────────────────────────┘
```

**Filtro categorie:** chip orizzontali in `SingleChildScrollView`, nessun `GridView`. Chip selezionato: sfondo `primaryContainer`, testo `primary`. Chip non selezionato: sfondo `surface`, bordo `outline`.

---

### 7.3 Dettaglio Attività

```
Stack
  [Immagine hero full-width, aspect 16:9]
  [AppBar trasparente: ← indietro        ♡ preferito  ⋮ condividi]

──────────────────────────────────────────
ScrollView
  
  Padding 16 dp
  Nome attività (displayMedium)
  [Chip categoria]
  
  ── Info rapide ─────────────────────────
  Row
    [Icona orario] [Orario oggi o "Chiuso"]
    [Chip stato apertura: Aperto/Chiuso]
  
  ── Descrizione ─────────────────────────
  Text (bodyLarge) — collassabile se > 4 righe con "Leggi di più"
  
  ── Orari settimanali ───────────────────
  ListTile compatto per ogni giorno (lunedì-domenica)
  
  ── Dove siamo ──────────────────────────
  [Mappa statica preview — tap per aprire app mappe]
  Text indirizzo
  
  ── Contatti ────────────────────────────
  [Pulsante 📞 Chiama — outline]
  [Pulsante 🌐 Sito web — outline]
  [Pulsante 💬 WhatsApp — outline, se presente]
  [Pulsante 📧 Email — outline, se presente]

  ── Galleria ────────────────────────────
  HorizontalScrollView immagini (120 dp altezza)

[Spazio bottom 80 dp per evitare sovrapposizione con nav bar]
Bottom Navigation Bar
```

---

### 7.4 Lista Eventi

```
AppBar
  "Eventi"                               [icona filtro]

──────────────────────────────────────────
  [Campo ricerca]
  [Chip: Tutti | Questa settimana | Questo mese]
  [ScrollView categorie evento]

──────────────────────────────────────────
ListView.separated
  [Card evento — layout orizzontale]
  ...

Bottom Navigation Bar
```

**Card evento (lista):**

```
┌──────────────────────────────────────────────────────┐
│  [Immagine 80×80  │  Titolo evento (headlineSmall)    │
│   radius 10]      │  📅 Gio 12 dic 2026, 21:00        │
│                   │  📍 Piazza Municipio               │
│                   │  [Chip categoria]                  │
└──────────────────────────────────────────────────────┘
```

---

### 7.5 Dettaglio Evento

```
Stack
  [Immagine hero full-width, aspect 16:9]
  [AppBar trasparente: ← indietro        ♡  ⋮]

──────────────────────────────────────────
ScrollView
  Titolo (displayMedium)
  [Chip categoria]
  
  ── Quando ──────────────────────────────
  Row [🗓 icona] [Data e ora completa]
  Row [⏱ icona] [Durata, se ends_at presente]
  
  ── Dove ────────────────────────────────
  Row [📍 icona] [Nome luogo, indirizzo]
  [Mappa preview — tap per aprire]
  
  ── Descrizione ─────────────────────────
  Text collapsibile
  
  ── Organizzatore ───────────────────────
  Text (se presente)
  
  ── Ingresso ────────────────────────────
  Text price_label (se presente)
  
  ── Azioni ──────────────────────────────
  [Pulsante "Vai alle indicazioni" — primario]
  [Pulsante "Condividi" — outline]
  [Link esterno info, se contact_url presente]

Bottom Navigation Bar
```

---

### 7.6 Scopri Cutro

```
AppBar
  "Scopri Cutro"

──────────────────────────────────────────
  [Campo ricerca luoghi]

Tab: [Luoghi] [Mappa]

── Tab Luoghi ──────────────────────────────
ListView.separated
  [Card luogo — layout orizzontale con immagine]
  ...

── Tab Mappa ───────────────────────────────
  [Mappa full-screen con marker]
  [Panel inferiore scorrevole con lista compatta]

Bottom Navigation Bar
```

**Card luogo (lista):**

```
┌──────────────────────────────────────────────────────┐
│  [Immagine 90×90  │  Nome luogo (headlineSmall)       │
│   radius 10]      │  Breve descrizione (bodySmall,    │
│                   │   max 2 righe, overflow ellipsis) │
│                   │  📍 Indirizzo                     │
└──────────────────────────────────────────────────────┘
```

---

### 7.7 Dettaglio Luogo

Struttura analoga al dettaglio attività:

- Hero image 16:9.
- Titolo + descrizione estesa.
- Mappa + indirizzo con tasto "Indicazioni".
- Eventuale sito web.
- Nessun contatto telefonico (non pertinente per luoghi culturali/turistici).

---

### 7.8 Servizi Utili

```
AppBar
  "Servizi utili"

──────────────────────────────────────────
  [Campo ricerca]
  [Chip categorie: Emergenze | Sanità | Comune | Trasporti | ...]

──────────────────────────────────────────
ListView.separated
  [Card servizio]
  ...

Bottom Navigation Bar
```

**Card servizio:**

```
┌──────────────────────────────────────────────────────┐
│  [Icona categoria  │  Titolo servizio                 │
│   40×40 dp,        │  [Chip categoria]                │
│   sfondo tondo     │  Descrizione breve (2 righe max) │
│   primaryContainer]│  🕐 Verificato il: GG/MM/AAAA   │
└──────────────────────────────────────────────────────┘
```

**Dettaglio servizio:**

```
AppBar con titolo

Descrizione completa
Fonte: [link fonte, se presente]
Verificato il: data
─────────────────────────────
Azioni
[Pulsante 📞 Chiama — primario, se phone presente]
[Pulsante 🌐 Sito web — outline, se website presente]
[Pulsante 🗺 Vedi indirizzo — outline, se address presente]
─────────────────────────────
⚠ Disclaimer: le informazioni sono aggiornate alla data indicata.
  Verificare sempre la fonte ufficiale per emergenze.
```

---

### 7.9 Preferiti

**Accesso:** tab nel profilo o voce dedicata raggiungibile dal profilo.

```
AppBar
  "I miei preferiti"

Tab: [Attività] [Eventi] [Luoghi]

── Tab Attività ────────────────────────────
  [Lista card attività, stile uguale alla lista principale]
  [Empty state: "Nessuna attività salvata — sfoglia le attività"]

── Tab Eventi ──────────────────────────────
  [Lista card eventi]
  [Se l'evento è passato: badge "Concluso" in overlay]
  [Se la scheda è stata rimossa: "Contenuto non più disponibile" — voce dimissibile]

── Tab Luoghi ──────────────────────────────
  [Lista card luoghi]
```

---

### 7.10 Autenticazione

#### Schermata di benvenuto (non autenticato)

```
[Logo CutroGo centrato, 80 dp]
[Headline: "Entra in CutroGo"]
[Sottotitolo: "Accedi o crea un account"]

[Pulsante "Accedi" — primario, full width]
[Pulsante "Crea account" — outline, full width]

[Link "Continua senza account" — testo, centrato]
```

#### Schermata Login

```
AppBar: "Accedi"   ←

[Campo Email]
[Campo Password — con occhio visibilità]
[Link "Password dimenticata?" — testo]

[Pulsante "Accedi" — primario, full width]
─────────────────────────────────────────
[Testo "Non hai un account?"]
[Link "Crea account" — testo]
```

#### Schermata Registrazione

```
AppBar: "Crea account"   ←

[Campo Nome]
[Campo Email]
[Campo Password]
[Campo Conferma password]

─────────────────────────────────────────
Tipo di account
  ◉ Account personale
    "Esplora Cutro, salva i tuoi preferiti"
  ○ Account attività / associazione
    "Gestisci la scheda della tua attività"
─────────────────────────────────────────

[Pulsante "Crea account" — primario, full width]
[Link privacy policy e termini — caption]
```

> **Nota:** il tipo di account viene salvato in `profiles.account_type`. La scelta non concede permessi aggiuntivi: l'approvazione admin della membership è sempre necessaria per modificare schede.

---

### 7.11 Profilo

#### Utente non autenticato

```
AppBar: "Profilo"

[Icona avatar placeholder 72 dp]
[Testo: "Non hai effettuato l'accesso"]

[Pulsante "Accedi" — primario]
[Pulsante "Crea account" — outline]
```

#### Utente autenticato — Account personale

```
AppBar: "Profilo"

── Header ──────────────────────────────────
[Avatar 72 dp]  Nome utente
                nome@email.com

── Sezioni ─────────────────────────────────
ListTile ♡  I miei preferiti           →
ListTile ⚙️  Impostazioni account        →
ListTile 🔒  Privacy e dati             →
ListTile ❓  Supporto                   →

── Aspetto ─────────────────────────────────
ListTile 🌙  Tema                     [segue §8]

── Sessione ────────────────────────────────
ListTile    Esci                       →
ListTile ⚠️ Elimina account             →  (destructive, rosso)
```

#### Utente autenticato — Account attività/associazione

Stesso layout del personale, con sezione aggiuntiva dopo i preferiti:

```
── La mia attività ─────────────────────────
ListTile 🏪  Le mie schede              →  (apre dashboard titolare)
ListTile 📋  Richieste inviate          →
```

---

### 7.12 Dashboard Titolare

**Accesso:** solo per account con `account_type = business` e almeno una membership.

```
AppBar: "Le mie attività"   ←

── Se nessuna scheda ───────────────────────
[Empty state con illustrazione]
"Non hai ancora una scheda attività"
[Pulsante "Richiedi una scheda" — primario]
[Link "Hai già un'attività su CutroGo? Associa il tuo account" — testo]

── Se scheda in revisione ──────────────────
[Card stato]
  Icona 🕐  "Richiesta in revisione"
  "Il tuo profilo è in fase di verifica da parte del nostro team."
  Richiesta inviata il: data

── Se scheda respinta ──────────────────────
[Card stato — colore error]
  Icona ✗  "Richiesta respinta"
  Motivazione: "..."
  [Pulsante "Invia una nuova richiesta" — outline]

── Se scheda approvata (membership attiva) ─
[Selettore attività se l'utente gestisce più schede]

[Card attività corrente con anteprima]
  Nome, stato pubblicazione, ultima modifica

[Pulsante "Modifica scheda" — primario]
[Pulsante "Gestisci orari" — outline]
[Pulsante "Gestisci immagini" — outline]
[Pulsante "Anteprima pubblica" — testo]
```

---

## 8. Preferenza tema nel Profilo

### 8.1 UI nel profilo

Nella sezione **Aspetto** del profilo, la voce "Tema" apre un bottom sheet (o naviga a una sottopagina).

**Bottom sheet tema:**

```
── Tema ─────────────────────────── ✕

  ◉ Automatico (segui sistema)
    Usa l'impostazione del dispositivo

  ○ Chiaro
    Sempre tema chiaro

  ○ Scuro
    Sempre tema scuro

[Pulsante "Salva" — primario, full width]
```

La selezione cambia immediatamente l'aspetto dell'app (anteprima in tempo reale). Il "Salva" persiste la scelta.

### 8.2 Modello dati

**Migrazione Supabase:**

```sql
-- supabase/migrations/YYYYMMDDHHMMSS_add_theme_preference.sql

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS theme_preference text
    NOT NULL DEFAULT 'system'
    CHECK (theme_preference IN ('system', 'light', 'dark'));

COMMENT ON COLUMN public.profiles.theme_preference IS
  'Preferenza tema UI: system = automatico, light = chiaro, dark = scuro';
```

**Policy RLS:** un utente può leggere e aggiornare solo il proprio record `profiles` (policy già esistente — nessuna modifica necessaria).

### 8.3 Provider Riverpod

```dart
// lib/features/profile/providers/theme_preference_provider.dart

enum ThemePreference { system, light, dark }

@riverpod
class ThemePreferenceNotifier extends _$ThemePreferenceNotifier {
  @override
  ThemePreference build() => ThemePreference.system;

  Future<void> setPreference(ThemePreference pref, {required String userId}) async {
    state = pref;
    await supabase
        .from('profiles')
        .update({'theme_preference': pref.name})
        .eq('id', userId);
  }

  Future<void> loadFromProfile(String userId) async {
    final data = await supabase
        .from('profiles')
        .select('theme_preference')
        .eq('id', userId)
        .single();
    state = ThemePreference.values.firstWhere(
      (e) => e.name == data['theme_preference'],
      orElse: () => ThemePreference.system,
    );
  }
}
```

**Avvio:** `loadFromProfile` viene chiamato al login e all'avvio dell'app se la sessione è attiva. Prima che il profilo sia caricato, si usa `ThemePreference.system` come default non bloccante.

---

## 9. Accessibilità

### 9.1 Contrasto

Tutti i testi devono rispettare le linee guida WCAG 2.1 AA:

| Tipo testo | Rapporto minimo |
|---|---|
| Corpo (≥ 14 sp) | 4.5:1 |
| Titoli (≥ 18 sp bold) | 3:1 |

Verificare la palette in entrambi i temi con strumenti come Color Contrast Analyzer.

### 9.2 Dimensioni area di tocco

- Minimo 48×48 dp per ogni elemento interattivo.
- Icone singole: wrappare in `InkWell` o `IconButton` con `iconSize` e padding adeguati.

### 9.3 Semantica

```dart
Semantics(
  label: 'Aggiungi ai preferiti',
  button: true,
  child: IconButton(icon: Icon(Icons.favorite_border), onPressed: onToggle),
)
```

- Usare `Semantics` o `MergeSemantics` dove necessario.
- Immagini decorative: `excludeFromSemantics: true`.
- Immagini informative: `Semantics(label: altText)`.

### 9.4 Localizzazione date

Tutte le date e orari mostrati in italiano, timezone `Europe/Rome`.

```dart
// Usare il package intl
import 'package:intl/intl.dart';

final formatter = DateFormat('EEEE d MMMM yyyy, HH:mm', 'it_IT');
final localDate = event.startsAt.toLocal(); // conversione timezone
final display = formatter.format(localDate);
```

---

## 10. Implementazione Flutter

### 10.1 Struttura tema

```
lib/app/theme/
├── app_colors.dart       # costanti colori
├── app_spacing.dart      # spaziatura e raggio
├── app_text_styles.dart  # stili tipografici
└── app_theme.dart        # lightTheme e darkTheme
```

### 10.2 Struttura widget condivisi

```
lib/core/widgets/
├── app_card.dart               # card base
├── app_chip.dart               # chip categoria e stato
├── app_search_field.dart       # campo ricerca
├── app_status_badge.dart       # badge stato pubblicazione
├── app_list_states.dart        # loading, error, empty state
├── app_hero_image.dart         # immagine hero con AppBar trasparente
├── app_section_header.dart     # intestazione sezione (home)
└── app_contact_buttons.dart    # pulsanti contatto (chiama, sito, ecc.)
```

### 10.3 Regole implementative

1. **Nessun colore hardcoded.** Sempre `Theme.of(context).colorScheme.*`.
2. **Nessun `TextStyle` inline.** Sempre `AppTextStyles.*`.
3. **Nessun `SizedBox` con valore non dal sistema.** Sempre `AppSpacing.*`.
4. **Card senza ombra.** Solo bordo sottile. L'ombra non funziona bene in tema scuro.
5. **Immagini:** sempre `CachedNetworkImage` con `placeholder` e `errorWidget`.
6. **SafeArea:** ogni schermata con `SafeArea` o `MediaQuery.of(context).padding` per bottom bar.
7. **Pull-to-refresh:** ogni lista principale ha `RefreshIndicator`.
8. **Paginazione:** ogni lista usa caricamento incrementale (no "carica tutto da Supabase").

### 10.4 Checklist per ogni nuova schermata

Verificare prima del merge:

- [ ] Loading state presente
- [ ] Error state con retry presente
- [ ] Empty state con messaggio contestuale presente
- [ ] Pull-to-refresh attivo (liste)
- [ ] Paginazione o caricamento progressivo (liste)
- [ ] Colori da `colorScheme`, non hardcoded
- [ ] Testi da `AppTextStyles`, non `fontSize` inline
- [ ] Aree di tocco ≥ 48 dp
- [ ] `Semantics` su icone interattive
- [ ] Date in italiano e timezone `Europe/Rome`
- [ ] Nessun dato hardcoded o di esempio
- [ ] Funziona in tema chiaro e scuro
- [ ] `flutter analyze` senza warning
- [ ] Widget test per lo stato principale

---

## Appendice — Mappa schermate

```
/ (home)
├── /businesses
│   └── /businesses/:id
├── /events
│   └── /events/:id
├── /discover
│   ├── /discover/places
│   │   └── /discover/places/:id
│   └── /discover/map
├── /services
│   └── /services/:id
└── /profile
    ├── /profile/login
    ├── /profile/register
    ├── /profile/favorites
    ├── /profile/settings
    │   └── /profile/settings/theme   ← preferenza tema
    ├── /profile/privacy
    └── /profile/dashboard            ← solo account attività
        ├── /profile/dashboard/request-new
        └── /profile/dashboard/manage/:businessId
```

---

*Documento di riferimento per il team di sviluppo CutroGo. Ogni modifica al design system deve essere documentata con la motivazione e aggiornata in questo file prima dell'implementazione.*
