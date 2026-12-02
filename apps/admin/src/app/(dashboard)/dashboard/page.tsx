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
      {collections.map((item, index) => {
        const collectionStats = stats[index];
        const total = Object.values(collectionStats).reduce(
          (sum, count) => sum + count,
          0,
        );
        const breakdown = [
          { key: "published", label: "Pubblicati", count: collectionStats.published ?? 0 },
          { key: "draft", label: "Bozze", count: collectionStats.draft ?? 0 },
          { key: "archived", label: "Archiviati", count: collectionStats.archived ?? 0 },
          ...(item.hasPending
            ? [{ key: "pending", label: "In revisione", count: collectionStats.pending ?? 0 }]
            : []),
        ];

        return (
          <Link
            className={`stat-card panel stat-card-${item.table}`}
            href={item.href}
            key={item.table}
          >
            <span className="stat-card-header">
              <span className="stat-label">{item.title}</span>
              <span className="stat-card-icon" aria-hidden="true">
                <svg viewBox="0 0 20 20">
                  <path d="M6 14 14 6M6 6h8v8" />
                </svg>
              </span>
            </span>
            <span className="stat-card-total">
              <strong>{total}</strong>
              <span>record complessivi</span>
            </span>
            <span className="stat-card-breakdown">
              {breakdown.map((status) => (
                <span className="stat-breakdown-item" key={status.key}>
                  <span
                    className={`status-dot status-dot-${status.key}`}
                    aria-hidden="true"
                  />
                  <span className="stat-breakdown-label">{status.label}</span>
                  <strong>{status.count}</strong>
                </span>
              ))}
            </span>
            <span className="stat-card-footer">
              <span>
                <strong>{reviewCounts[index]}</strong> da verificare
              </span>
              <span aria-hidden="true">→</span>
            </span>
          </Link>
        );
      })}
      <Link className="stat-card panel stat-highlight" href="/requests">
        <span className="stat-card-header">
          <span className="stat-label">Richieste in revisione</span>
          <span className="stat-card-icon" aria-hidden="true">
            <svg viewBox="0 0 20 20">
              <path d="M10 3v7l4 2M18 10a8 8 0 1 1-2.34-5.66" />
            </svg>
          </span>
        </span>
        <span className="stat-card-total">
          <strong>{requests.count ?? 0}</strong>
          <span>richieste da valutare</span>
        </span>
        <span className="stat-card-breakdown stat-card-note">
          Controlla le richieste di accesso per le attività locali.
        </span>
        <span className="stat-card-footer">
          <span>Gestisci le richieste</span>
          <span aria-hidden="true">→</span>
        </span>
      </Link>
    </section>
  );
}
