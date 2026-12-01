# Prompt Tecnico — Fix & Miglioramenti App CutroGo
> Sei uno sviluppatore senior full-stack con esperienza in React Native / PWA e UI/UX mobile-first.
> Risolvi i seguenti punti nell'ordine indicato, uno alla volta, mostrando il codice completo per ogni modifica.

---

## 1. Tasto Indietro — Navigazione alla Home (Mobile)

**Problema:** Il tasto indietro del dispositivo (Android hardware back button / gesture iOS) esce dall'app invece di tornare alla schermata Home dell'applicazione.

**Obiettivo:** Intercettare l'evento back e reindirizzare sempre alla Home, tranne quando si è già sulla Home (in quel caso minimizza l'app o mostra un dialog "Vuoi uscire?").

**Implementazione attesa:**

- Se il framework è **React Native**: usa `BackHandler` di `react-native` con `useFocusEffect` per registrare/deregistrare il listener su ogni screen.
- Se è una **PWA / Web App**: intercetta `popstate` e gestisci manualmente lo stack di navigazione con `history.pushState`.
- Se è **Flutter**: usa `WillPopScope` o il nuovo `PopScope` (Flutter 3.12+).

```
Logica da implementare:
- Utente su qualsiasi schermata interna → back → torna a Home
- Utente già su Home → back → dialog "Vuoi uscire da CutroGo?" [Annulla] [Esci]
- NON usare navigation.goBack() generico — definisci una root navigation guard
```

**Output atteso:** Codice del navigation guard/wrapper completo, con gestione del ciclo di vita del listener.

---

## 2. Area Profilo — Redesign Layout Mobile

**Problema:** Il layout dell'area profilo è da rivedere per mobile.

**Obiettivo:** Ridisegnare completamente la schermata profilo utente per mobile, seguendo questi principi:

**Struttura visiva attesa:**

```
┌─────────────────────────────┐
│  ←   Il mio profilo     ⚙️  │  ← header con titolo centrato
├─────────────────────────────┤
│                             │
│        [Avatar 80px]        │  ← foto profilo centrata, cerchio
│       Nome Cognome          │  ← Fraunces o serif, 20px bold
│       @username             │  ← muted, 14px
│                             │
│  ┌─────────────────────┐    │
│  │ 📧 email@email.com  │    │  ← info row con icona
│  ├─────────────────────┤    │
│  │ 📞 +39 000 000 000  │    │
│  ├─────────────────────┤    │
│  │ 📍 Cutro, KR        │    │
│  └─────────────────────┘    │
│                             │
│  [Modifica Profilo]         │  ← CTA primario full-width
│  [Le mie attività]          │  ← CTA secondario outline
│  [Preferenze notifiche]     │
│                             │
│  [Esci dall'account]        │  ← testo rosso, bottom, no button
└─────────────────────────────┘
```

**Specifiche UI:**

- Sfondo pagina: `#F7F6F2`
- Card info: `border-radius: 12px`, `background: #FFFFFF`, `padding: 16px`
- Ogni info row: `height: 52px`, `border-bottom: 1px solid #E2E0D8`, icona a sinistra `20px`, testo `16px`
- Avatar: cerchio `80px`, border `3px solid #1B4F72`, placeholder iniziali se nessuna foto
- Separazione sezioni con `margin: 24px 0`, nessun divider decorativo tra sezioni distinte
- Logout: `color: #C0392B`, `font-size: 14px`, centrato, solo testo cliccabile — nessun bottone rosso

**Output atteso:** Componente schermata profilo completo (JSX/TSX o equivalente) con stili inline o StyleSheet.

---

## 3. Badge/Logo Attività — Upload Foto con Ritaglio Circolare (Mobile)

**Problema:** I badge/loghi delle sezioni Attività, Scopri e Servizi non sono personalizzabili.

**Obiettivo:** Permettere all'utente/amministratore di caricare un'immagine personalizzata per ogni badge/logo, con ritaglio automatico a cerchio.

**Flusso UX atteso:**

```
[Tocca il badge] → Bottom Sheet con opzioni:
  ├── 📷 Scatta foto
  ├── 🖼️ Scegli dalla galleria
  └── ✕ Annulla

→ Dopo selezione: Schermata di ritaglio circolare
  ├── Preview immagine con overlay circolare (draggable/zoomable)
  ├── [Annulla]  [Conferma ritaglio]

→ Dopo conferma: il badge mostra la nuova immagine circolare
```

**Librerie consigliate:**

- React Native: `react-native-image-crop-picker` + `react-native-image-picker`
- Web/PWA: `cropperjs` o `react-easy-crop` con output canvas come `Blob`
- Flutter: `image_cropper` package

**Specifiche tecniche:**

- Output immagine: `JPEG`, qualità `85%`, dimensione massima `512x512px`
- Forma crop: cerchio forzato (aspect ratio `1:1`, mask circolare)
- Upload: `multipart/form-data` verso endpoint esistente o Firebase Storage
- Fallback: se nessuna immagine caricata, mostrare icona di default della categoria con sfondo colorato per categoria (`#1B4F72` attività, `#2E7D5A` scopri, `#E8A020` servizi)
- Lo stato dell'immagine va persistito localmente (AsyncStorage / localStorage) e sincronizzato con il backend

**Output atteso:** Componente `BadgeUploader` riutilizzabile con prop `category`, `currentImage`, `onImageChange`.

---

## 4. Form Indirizzi — Rimozione Campi e Ricerca Dinamica con API (Mobile + WebApp)

**Problema:** I form contengono i campi Longitudine, Latitudine e Slug (webapp) che devono essere rimossi. L'indirizzo va gestito con una barra di ricerca dinamica.

### 4a. Rimozione campi

Rimuovi completamente dai form (sia lato frontend che lato backend/validazione):
- Campo `latitudine` (e relativa label)
- Campo `longitudine` (e relativa label)
- Campo `slug` nella versione webapp

Questi valori, se necessari internamente, devono essere **derivati automaticamente** dall'indirizzo selezionato tramite geocoding — mai esposti all'utente.

### 4b. Barra di ricerca indirizzo dinamica

**API da integrare:** Google Places Autocomplete API  
**Endpoint:** `https://maps.googleapis.com/maps/api/place/autocomplete/json`  
**Parametro consigliato:** `components=country:it` per limitare ai risultati italiani

**Comportamento atteso:**

```
Utente digita nel campo "Indirizzo" →
  → dopo 300ms (debounce) → chiamata Places Autocomplete
  → dropdown con max 5 suggerimenti formattati
  → utente seleziona → campo si popola con indirizzo completo formattato
  → chiamata Places Details per ottenere lat/lng (salvati in stato, NON mostrati)
  → campo indirizzo: read-only dopo selezione, con [✕] per resettare
```

**Struttura del componente:**

```javascript
// Props del componente AddressSearchInput
{
  value: string,
  onChange: (address: string, lat: number, lng: number) => void,
  placeholder?: string,  // default: "Cerca indirizzo..."
  country?: string       // default: "it"
}
```

**Formato suggerimento nel dropdown:**
```
📍 Via Roma, 1
   Cutro, Calabria, Italia
```
Nome via in grassetto `16px`, città/regione sotto in muted `13px`.

### 4c. Bottone "Indicazioni stradali" → Google Maps

Dopo che l'utente ha selezionato un indirizzo, mostrare un bottone/link:

```
🗺️ Indicazioni stradali
```

Al tap, aprire Google Maps con l'indirizzo selezionato:

```javascript
// Mobile (React Native)
const openGoogleMaps = (address: string) => {
  const encoded = encodeURIComponent(address);
  const url = Platform.select({
    ios: `maps:0,0?q=${encoded}`,
    android: `geo:0,0?q=${encoded}`
  });
  // Fallback se Maps non disponibile:
  const webUrl = `https://www.google.com/maps/search/?api=1&query=${encoded}`;
  Linking.canOpenURL(url)
    .then(supported => Linking.openURL(supported ? url : webUrl));
};

// Web/PWA
window.open(`https://www.google.com/maps/search/?api=1&query=${encoded}`, '_blank');
```

**Stile bottone:**
- `background: transparent`, `border: 1px solid #1B4F72`, `border-radius: 8px`
- `color: #1B4F72`, `padding: 10px 16px`, icona mappa a sinistra
- Visibile solo dopo selezione indirizzo valida

**Output atteso:** Componente `AddressSearchInput` completo con integrazione Places API, gestione errori (quota, rete), e bottone indicazioni.

---

## 5. Logo CutroGo — Mobile e WebApp

**Obiettivo:** Creare un logo distintivo per CutroGo in due varianti: **mobile** (icona app, quadrata con angoli arrotondati) e **webapp** (orizzontale con testo).

**Brief del logo:**

- **Nome:** CutroGo
- **Identità:** App civica per la città di Cutro (Calabria) — scoperta eventi, attività, servizi locali
- **Tono visivo:** Moderno, caldo, civico — non istituzionale freddo, non folkloristico
- **Colori:** Usare la palette esistente (`#1B4F72` blu primario, `#E8A020` ocra accent)

**Variante Mobile — Icona App (1024x1024px, esportare anche 512x512 e 192x192):**

```
Concept:
- Forma: quadrato con border-radius 22% (stile iOS)
- Sfondo: gradiente sottile da #1B4F72 a #1A3A5C
- Simbolo: lettera "C" stilizzata che incorpora un pin di localizzazione
  o in alternativa un cerchio aperto (a forma di "Go") con una freccia
  che indica il movimento nella città
- Il simbolo è in bianco o ocra #E8A020
- NON usare font generici — il simbolo deve funzionare senza testo
```

**Variante WebApp — Logo orizzontale (SVG scalabile):**

```
Concept:
- Icona a sinistra (versione semplificata del simbolo mobile, 32x32px)
- Testo "Cutro" in Fraunces serif, peso 600, colore #1B4F72
- Testo "Go" in DM Sans, peso 700, colore #E8A020 — stesso baseline di "Cutro"
- Nessuna tagline sotto — il logo deve respirare
- Versione dark: icona e "Cutro" in bianco, "Go" in #E8A020
```

**Deliverable richiesti:**

| File | Formato | Uso |
|---|---|---|
| `cutrogo-icon-1024.png` | PNG 1024x1024 | Store iOS/Android |
| `cutrogo-icon-512.png` | PNG 512x512 | PWA manifest |
| `cutrogo-icon-192.png` | PNG 192x192 | PWA favicon |
| `cutrogo-logo-horizontal.svg` | SVG | Header webapp |
| `cutrogo-logo-dark.svg` | SVG | Header su sfondi scuri |
| `cutrogo-favicon.ico` | ICO 32x32 | Browser tab |

**Output atteso:** Codice SVG inline per il logo orizzontale (webapp), pronto per essere incollato nel componente Header. Per le icone mobile, fornire il codice SVG dell'icona e le istruzioni per esportarla nei formati PNG richiesti tramite Figma, Inkscape o script Node.js con `sharp`.

---

## Note Generali di Implementazione

- Ogni fix va implementato senza rompere le funzionalità esistenti — usare feature flags se necessario
- Testare ogni modifica su **iOS 15+** e **Android 10+** (mobile) e **Chrome/Safari ultimi 2 anni** (webapp)
- Nessun campo rimosso dal backend senza prima verificare che non sia usato in query o filtri esistenti
- Le API key (Google Places) vanno gestite tramite variabili d'ambiente — mai hardcoded nel codice
- Per i componenti riutilizzabili, documentare le props con TypeScript o JSDoc
