import Image from "next/image";
import Link from "next/link";
import { Suspense } from "react";
import { redirect } from "next/navigation";
import { connection } from "next/server";

import { signOut } from "@/app/actions/auth";
import {
  AdminNavigation,
  AdminNavigationFallback,
} from "@/components/admin-navigation";
import { requireAdminPage } from "@/lib/admin";

export default function DashboardLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <Suspense fallback={<div className="setup-page">Verifica sessione…</div>}>
      <ProtectedDashboard>{children}</ProtectedDashboard>
    </Suspense>
  );
}

async function ProtectedDashboard({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  await connection();
  const auth = await requireAdminPage();
  if (auth.state === "unconfigured") {
    return (
      <main className="setup-page">
        <section className="panel setup-card">
          <p className="eyebrow">Configurazione necessaria</p>
          <h1>Collega il progetto Supabase</h1>
          <p className="muted">
            Aggiungi <code>NEXT_PUBLIC_SUPABASE_URL</code> e{" "}
            <code>NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY</code> in{" "}
            <code>apps/admin/.env.local</code>, poi riavvia Next.js.
          </p>
          <p className="muted">
            Non inserire mai una chiave <code>service_role</code> in variabili
            pubbliche o nel browser.
          </p>
        </section>
      </main>
    );
  }
  if (!auth.user) redirect("/login");

  return (
    <div className="admin-shell">
      <aside className="sidebar">
        <Link aria-label="CutroGo Admin" className="brand-lockup" href="/dashboard">
          <Image
            alt="CutroGo"
            height={40}
            priority
            src="/cutrogo-logo-dark.svg"
            width={196}
          />
        </Link>
        <Suspense fallback={<AdminNavigationFallback />}>
          <AdminNavigation />
        </Suspense>
        <div className="sidebar-footer">
          <span>{auth.user.email}</span>
          <form action={signOut}>
            <button className="button button-quiet" type="submit">
              Esci
            </button>
          </form>
        </div>
      </aside>
      <main className="admin-main">{children}</main>
    </div>
  );
}
