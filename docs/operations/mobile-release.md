# Preparazione build mobile

## Android

I build `release` usano la signing config `release` del progetto. Prima della
prima build di distribuzione:

1. Concordare il package ID definitivo e non cambiarlo dopo la pubblicazione.
   Il repository usa attualmente `it.cutrogo.cutrogo_mobile`; verificarlo con
   il proprietario dell'app e con gli account store.
2. Generare una chiave upload con `keytool` e conservarne keystore e password
   in un password manager/backup sicuro, fuori dal repository.
3. Creare `apps/mobile/android/key.properties` localmente, file escluso da Git:

   ```properties
   storePassword=PASSWORD_KEYSTORE
   keyPassword=PASSWORD_CHIAVE
   keyAlias=ALIAS_CHIAVE
   storeFile=PERCORSO_LOCALE_AL_KEYSTORE
   ```

4. Verificare che il build release sia firmato con la chiave attesa e provare
   installazione, upgrade e deep link su un dispositivo Android.

Non usare la chiave debug per pubblicare e non caricare keystore o password nel
repository o nei log CI. La CI può compilare il debug senza signing secrets; la
release firmata va eseguita solo in un ambiente protetto configurato dal team.

## iOS

La build e la verifica iOS richiedono macOS e Xcode. Definire Bundle ID,
certificati, provisioning profile, APNs e account App Store Connect con il
proprietario dell'app; non inserire certificati o password nel repository.
Confermare inoltre il redirect Supabase `it.cutrogo.mobile://login-callback/`
su un dispositivo reale.

## Attività ancora da completare

- Conferma ufficiale di package ID e Bundle ID.
- Configurazione degli account Play Console/App Store Connect e delle relative
  chiavi di firma.
- Privacy policy, termini, supporto e materiali store approvati.
- Test su dispositivi reali e beta privata prima della pubblicazione.
