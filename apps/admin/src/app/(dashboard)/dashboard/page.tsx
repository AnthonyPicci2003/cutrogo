import Link from "next/link";
import { Suspense } from "react";
import { connection } from "next/server";

import { createSupabaseServerClient } from "@/lib/supabase/server";

const collections = [
  { title: "Attività", table: "businesses", href: "/businesses", hasPending: true },
  { title: "Eventi", table: "events", href: "/events", hasPending: true },
  { title: "Luoghi", table: "places", href: "/places", hasPending: false },
  { title: "Servizi utili", table: "useful_services", href: "/services", hasPending: false },
] as const;

function getDashboardReviewWindow() {
  const now = new Date();
  return {
    now: now.toISOString(),
    reviewCutoff: new Date(now.getTime() - 90 * 24 * 60 * 60 * 1000).toISOString(),
  };
}

export default function DashboardPage() {
  return (
    <>
      <header className="page-heading">
        <div>
          <p className="eyebrow">Area amministrativa</p>
          <h1>Il territorio, in un colpo d’occhio</h1>
          <p className="muted">
            Contenuti locali e richieste editoriali, raccolti in un unico spazio.
          </p>
        </div>
        <Link className="button button-primary" href="/events">
          Gestisci eventi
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
          <h2>Un catalogo utile, aggiornato da tutti</h2>
          <p className="muted">
            Pubblica attività, luoghi ed eventi con informazioni verificate.
            Ogni aggiornamento aiuta cittadini e visitatori a vivere Cutro.
          </p>
        </div>
        <div className="welcome-links">
          <Link href="/requests">Esamina le richieste</Link>
          <Link href="/events">Aggiungi un evento</Link>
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
  const { now, reviewCutoff } = getDashboardReviewWindow();
  const [stats, requests, reviewCounts] = await Promise.all([
    Promise.all(
      collections.map(async ({ table, hasPending }) => {
        const statuses = ["published", "draft", "archived", ...(hasPending ? ["pending"] : [])];
        const counts = await Promise.all(statuses.map(async (status) => {
          const { count, error } = await supabase
            .from(table)
            .select("id", { count: "exact", head: true })
            .eq("status", status);
          if (error) throw error;
          return [status, count ?? 0] as const;
        }));
        return Object.fromEntries(counts) as Record<string, number>;
      }),
    ),
    supabase
      .from("business_memberships")
      .select("id", { count: "exact", head: true })
      .eq("status", "pending"),
    Promise.all(
      collections.map(async ({ table }) => {
        let query = supabase
          .from(table)
          .select("id", { count: "exact", head: true })
          .eq("status", "published");
        if (table === "useful_services") {
          query = query.or(
            `verified_at.is.null,verified_at.lt.${reviewCutoff}`,
          );
        } else {
          query = query.lt("updated_at", reviewCutoff);
        }
        if (table === "events") query = query.gte("starts_at", now);
        const { count, error } = await query;
        if (error) throw error;
        return count ?? 0;
      }),
    ),
  ]);
  if (requests.error) throw requests.error;

  return (
    <section className="stats-grid">
      {collections.map((item, index) => (
        <Link className="stat-card panel" href={item.href} key={item.table}>
          <span className="stat-label">{item.title}</span>
          <strong>{Object.values(stats[index]).reduce((sum, count) => sum + count, 0)}</strong>
          <span className="muted tiny">record nel catalogo</span>
          <span className="muted tiny">
            {stats[index].published ?? 0} pubblicati · {stats[index].draft ?? 0} bozze · {stats[index].archived ?? 0} archiviati
            {item.hasPending ? ` · ${stats[index].pending ?? 0} in revisione` : ""}
          </span>
          <span className="muted tiny">
            {reviewCounts[index]} da verificare
          </span>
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
