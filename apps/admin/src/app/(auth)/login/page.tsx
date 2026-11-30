import Image from "next/image";
import Link from "next/link";
import { Suspense } from "react";

import { signIn } from "@/app/actions/auth";
import { getSupabaseConfig } from "@/lib/supabase/server";

type LoginPageProps = {
  searchParams: Promise<{ error?: string }>;
};

export default function LoginPage({ searchParams }: LoginPageProps) {
  return (
    <Suspense fallback={<main className="auth-page">Caricamento…</main>}>
      <LoginContent searchParams={searchParams} />
    </Suspense>
  );
}

async function LoginContent({ searchParams }: LoginPageProps) {
  const { error } = await searchParams;
  const configured = Boolean(getSupabaseConfig());

  return (
    <main className="auth-page">
      <section className="auth-card panel">
        <Link className="brand-lockup" href="/">
          <Image
            alt="CutroGo"
            height={40}
            priority
            src="/cutrogo-logo-horizontal.svg"
            width={196}
          />
        </Link>
        <p className="eyebrow">Area riservata</p>
        <h1>Accedi al pannello</h1>
        <p className="muted">
          Gestisci attività, eventi, luoghi e servizi pubblicati su CutroGo.
        </p>
        {error && <p className="alert alert-error">{error}</p>}
        {!configured ? (
          <div className="alert">
            Configura <code>NEXT_PUBLIC_SUPABASE_URL</code> e una chiave
            publishable/anon in <code>apps/admin/.env.local</code> per attivare
            l’accesso.
          </div>
        ) : (
          <form action={signIn} className="form-stack">
            <label>
              Email
              <input name="email" type="email" autoComplete="email" required />
            </label>
            <label>
              Password
              <input
                name="password"
                type="password"
                autoComplete="current-password"
                minLength={8}
                required
              />
            </label>
            <button className="button button-primary" type="submit">
              Accedi
            </button>
          </form>
        )}
        <p className="muted tiny">
          L’accesso è riservato agli utenti con ruolo amministrativo assegnato
          da un super admin.
        </p>
      </section>
    </main>
  );
}
