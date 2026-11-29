import Link from "next/link";
import { Suspense } from "react";
import { connection } from "next/server";

import { createSupabaseServerClient } from "@/lib/supabase/server";

const collections = [
  { title: "Attività", table: "businesses", href: "/businesses" },
  { title: "Eventi", table: "events", href: "/events" },
  { title: "Luoghi", table: "places", href: "/places" },
  { title: "Servizi utili", table: "useful_services", href: "/services" },
] as const;

export default function DashboardPage() {
  return (
    <>
      <header className="page-heading">
        <div>
          <p className="eyebrow">Pannello di controllo</p>
          <h1>Buongiorno</h1>
          <p className="muted">
            Contenuti e richieste editoriali in un unico posto.
          </p>
        </div>
        <Link className="button button-primary" href="/businesses">
          Gestisci contenuti
        </Link>
      </header>
      <Suspense
        fallback={
          <section className="panel empty-state" aria-live="polite">
            Caricamento della panoramica…
          </section>
        }
      >
        <DashboardStats />
      </Suspense>
      <section className="panel welcome-panel">
        <div>
          <p className="eyebrow">Prossimo passo</p>
          <h2>Costruiamo il catalogo locale</h2>
          <p className="muted">
            Crea schede accurate, aggiungi le fonti e pubblica solo contenuti
            verificati. Le modifiche vengono salvate in Supabase.
          </p>
        </div>
        <div className="welcome-links">
          <Link href="/requests">Esamina richieste →</Link>
          <Link href="/events">Aggiungi un evento →</Link>
        </div>
      </section>
    </>
  );
}

async function DashboardStats() {
  await connection();
  const supabase = await createSupabaseServerClient();
  if (!supabase) {
    return <section className="panel empty-state">Collega Supabase per caricare la panoramica.</section>;
  }
  const [counts, requests] = await Promise.all([
    Promise.all(
      collections.map(async ({ table }) => {
        const { count, error } = await supabase
          .from(table)
          .select("id", { count: "exact", head: true });
        if (error) throw error;
        return count ?? 0;
      }),
    ),
    supabase
      .from("business_memberships")
      .select("id", { count: "exact", head: true })
      .eq("status", "pending"),
  ]);
  if (requests.error) throw requests.error;

  return (
    <section className="stats-grid">
      {collections.map((item, index) => (
        <Link className="stat-card panel" href={item.href} key={item.table}>
          <span className="stat-label">{item.title}</span>
          <strong>{counts[index]}</strong>
          <span className="muted tiny">record nel catalogo</span>
        </Link>
      ))}
      <Link className="stat-card stat-highlight" href="/requests">
        <span className="stat-label">Richieste in revisione</span>
        <strong>{requests.count ?? 0}</strong>
        <span className="tiny">Verifica richieste attività</span>
      </Link>
    </section>
  );
}
