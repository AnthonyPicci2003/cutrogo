"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";

import { reviewBusinessRequest } from "@/app/actions/resources";

type RequestRecord = {
  id: string;
  userId: string;
  role: string;
  createdAt: string;
  business: {
    id: string;
    name: string;
    address: string | null;
    status: string;
    phone: string | null;
    email: string | null;
    website_url: string | null;
    whatsapp_number: string | null;
    short_description: string | null;
    description: string | null;
    latitude: number | null;
    longitude: number | null;
    category: { name: string }[] | { name: string } | null;
  } | null;
  profile: {
    id: string;
    display_name: string | null;
    account_type: string;
    business_name: string | null;
  } | null;
};

function businessContactSummary(business: NonNullable<RequestRecord["business"]>) {
  const category = Array.isArray(business.category)
    ? business.category[0]?.name
    : business.category?.name;
  return [
    category,
    business.phone,
    business.email,
    business.whatsapp_number,
    business.website_url,
  ]
    .filter(Boolean)
    .join(" · ") || "Contatti non indicati";
}

export function MembershipReview({
  requests,
}: {
  requests: RequestRecord[];
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [errorMessage, setErrorMessage] = useState("");

  function review(id: string, approve: boolean) {
    const note = approve ? "" : window.prompt("Motiva il rifiuto della richiesta:")?.trim();
    if (!approve && !note) {
      setErrorMessage("Inserisci una motivazione per rifiutare la richiesta.");
      return;
    }
    setErrorMessage("");
    startTransition(() => {
      void reviewBusinessRequest(id, approve, note ?? "").then((result) => {
        if (result.error) {
          setErrorMessage(result.error);
          return;
        }
        router.refresh();
      });
    });
  }

  if (requests.length === 0) {
    return <section className="panel empty-state">Non ci sono richieste da esaminare.</section>;
  }

  return (
    <div className="review-queue">
      {errorMessage && <p className="alert alert-error">{errorMessage}</p>}
      <header className="review-queue-heading">
        <div>
          <h2>Da esaminare</h2>
          <p className="muted">Controlla i dati prima di approvare o rifiutare.</p>
        </div>
        <span className="review-count">
          {requests.length} {requests.length === 1 ? "richiesta" : "richieste"}
        </span>
      </header>
      <div className="review-cards">
        {requests.map((request) => (
          <article className="panel request-card request-card-membership" key={request.id}>
            <div>
              <p className="eyebrow">
                {request.role === "owner" ? "Titolare" : "Collaboratore"}
              </p>
              <h2>{request.business?.name ?? "Attività non disponibile"}</h2>
              <p className="muted">
                {request.business?.address ?? "Indirizzo non indicato"}
                {request.business?.status === "pending" ? " · Nuova scheda" : " · Richiesta di associazione"}
              </p>
              <p className="tiny muted">
                {request.profile?.display_name || "Utente"} · ID {request.userId} ·{" "}
                {new Date(request.createdAt).toLocaleDateString("it-IT")}
              </p>
              <p className="tiny muted">
                Account: {request.profile?.account_type === "business" ? "Attività/associazione" : "Personale"}
                {request.profile?.business_name ? ` · Dichiarato: ${request.profile.business_name}` : ""}
              </p>
              {request.business && (
                <p className="muted">
                  {businessContactSummary(request.business)}
                </p>
              )}
              {request.business?.short_description && <p>{request.business.short_description}</p>}
              {request.business?.description && <p className="muted">{request.business.description}</p>}
              {request.business?.latitude != null && request.business.longitude != null && (
                <p className="tiny muted">
                  Coordinate: {request.business.latitude}, {request.business.longitude}
                </p>
              )}
            </div>
            <div className="request-actions">
              <button
                className="button button-primary"
                disabled={pending || !request.business}
                onClick={() => review(request.id, true)}
                type="button"
              >
                Approva
              </button>
              <button
                className="button button-danger"
                disabled={pending}
                onClick={() => review(request.id, false)}
                type="button"
              >
                Rifiuta
              </button>
            </div>
          </article>
        ))}
      </div>
    </div>
  );
}
