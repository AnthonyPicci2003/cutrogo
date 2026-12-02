import { Suspense } from "react";
import { AccountTypeRequestReview } from "@/components/account-type-request-review";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { connection } from "next/server";

export const instant = false;

type AccountRequest = {
  id: string;
  user_id: string;
  business_name: string;
  created_at: string;
};

type ProfileInfo = {
  id: string;
  display_name: string | null;
};

export default function AccountRequestsPage() {
  return (
    <div className="admin-content">
      <Suspense
        fallback={<section className="panel empty-state">Caricamento richieste…</section>}
      >
        <AccountRequestsContent />
      </Suspense>
    </div>
  );
}

async function AccountRequestsContent() {
  await connection();
  const supabase = await createSupabaseServerClient();
  if (!supabase) {
    return (
      <section className="panel empty-state">
        Collega Supabase per consultare le richieste.
      </section>
    );
  }

  const { data: requests, error } = await supabase
    .from("account_type_change_requests")
    .select("id,user_id,business_name,created_at")
    .eq("status", "pending")
    .order("created_at");
  if (error) {
    if (
      (error.code === "PGRST205" || error.code === "42P01") &&
      error.message.includes("account_type_change_requests")
    ) {
      return (
        <section className="panel empty-state" role="alert">
          <h2>Migrazione Supabase necessaria</h2>
          <p>
            La tabella per le richieste di cambio account non è disponibile nel
            progetto collegato. Applica la migrazione{" "}
            <code>20261201000002_account_type_change_requests.sql</code>; se è
            già applicata, aggiorna la cache dello schema API di Supabase.
          </p>
        </section>
      );
    }
    throw error;
  }

  const userIds = [...new Set(requests.map((request) => request.user_id))];
  const { data: profiles, error: profilesError } = userIds.length
    ? await supabase
        .from("profiles")
        .select("id,display_name")
        .in("id", userIds)
    : { data: [] as ProfileInfo[], error: null };
  if (profilesError) throw profilesError;

  const displayNames = new Map(
    (profiles ?? []).map((profile) => [profile.id, profile.display_name]),
  );
  const items = (requests as AccountRequest[]).map((request) => ({
    id: request.id,
    userId: request.user_id,
    displayName: displayNames.get(request.user_id) ?? null,
    businessName: request.business_name,
    createdAt: request.created_at,
  }));

  return (
    <>
      <header className="page-heading">
        <div>
          <p className="eyebrow">Verifica account</p>
          <h1>Richieste account attività</h1>
          <p className="muted">
            L’approvazione abilita solo il percorso per inviare richieste;
            l’accesso in modifica richiede comunque una membership approvata.
          </p>
        </div>
      </header>
      <AccountTypeRequestReview requests={items} />
    </>
  );
}
