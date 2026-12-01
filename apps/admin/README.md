# CutroGo Admin

Pannello Next.js riservato ad amministratori ed editor per gestire attività,
categorie, eventi, luoghi, servizi utili e richieste di associazione.

## Sviluppo locale

1. Avvia Supabase locale dalla root seguendo
   [`docs/operations/local-development.md`](../../docs/operations/local-development.md).
2. Copia `.env.example` in `.env.local` e configura solo URL e chiave pubblica
   Supabase locali.
3. Esegui:

   ```sh
   npm ci
   npm run dev
   ```

L'applicazione è disponibile su `http://localhost:3000`. Per assegnare il primo
super admin, segui la procedura protetta in
[`docs/database/access-control.md`](../../docs/database/access-control.md).
Il pannello non consente auto-registrazione amministrativa.

## Verifiche

```sh
npm run lint
npx next typegen
npx tsc --noEmit
npm run build
```

Usare progetti Supabase distinti per sviluppo, staging e produzione. Non
inserire mai chiavi `service_role`, password database o credenziali di firma
nel bundle o nel repository. Per i runbook completi vedere
[`docs/operations/supabase-setup.md`](../../docs/operations/supabase-setup.md)
e [`docs/operations/release-checklist.md`](../../docs/operations/release-checklist.md).
