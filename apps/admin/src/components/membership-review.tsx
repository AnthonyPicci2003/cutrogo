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
  } | null;
  profile: {
    id: string;
    display_name: string | null;
  } | null;
};

export function MembershipReview({
  requests,
}: {
  requests: RequestRecord[];
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [errorMessage, setErrorMessage] = useState("");

  function review(id: string, approve: boolean) {
    setErrorMessage("");
    startTransition(() => {
      void reviewBusinessRequest(id, approve).then((result) => {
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
    <div>
      {errorMessage && <p className="alert alert-error">{errorMessage}</p>}
      {requests.map((request) => (
        <article className="panel request-card" key={request.id}>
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
  );
}
