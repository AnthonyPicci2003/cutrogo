"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";

import { reviewAccountTypeRequest } from "@/app/actions/resources";

type AccountRequest = {
  id: string;
  userId: string;
  displayName: string | null;
  businessName: string;
  createdAt: string;
};

export function AccountTypeRequestReview({
  requests,
}: {
  requests: AccountRequest[];
}) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [reviewNotes, setReviewNotes] = useState<Record<string, string>>({});
  const [message, setMessage] = useState("");

  function review(id: string, approve: boolean) {
    const note = reviewNotes[id]?.trim() ?? "";
    if (!approve && !note) {
      setMessage("Inserisci una motivazione per rifiutare la richiesta.");
      return;
    }
    setMessage("");
    startTransition(() => {
      void reviewAccountTypeRequest(id, approve, note).then((result) => {
        if (result.error) {
          setMessage(result.error);
          return;
        }
        router.refresh();
      });
    });
  }

  if (!requests.length) {
    return (
      <section className="panel empty-state">
        Non ci sono richieste account da esaminare.
      </section>
    );
  }

  return (
    <div className="review-queue">
      {message && <p className="alert alert-error">{message}</p>}
      <header className="review-queue-heading">
        <div>
          <h2>Da esaminare</h2>
          <p className="muted">Controlla la richiesta e aggiungi una nota in caso di rifiuto.</p>
        </div>
        <span className="review-count">
          {requests.length} {requests.length === 1 ? "richiesta" : "richieste"}
        </span>
      </header>
      <div className="review-cards">
        {requests.map((request) => (
          <article className="panel request-card request-card-account" key={request.id}>
            <div>
              <p className="eyebrow">Richiesta di account attività</p>
              <h2>{request.businessName}</h2>
              <p className="muted">
                {request.displayName || "Utente"} · ID {request.userId} ·{" "}
                {new Date(request.createdAt).toLocaleDateString("it-IT")}
              </p>
            </div>
            <label className="field">
              Nota di revisione
              <textarea
                maxLength={1000}
                onChange={(event) =>
                  setReviewNotes((current) => ({
                    ...current,
                    [request.id]: event.currentTarget.value,
                  }))
                }
                value={reviewNotes[request.id] ?? ""}
              />
            </label>
            <div className="request-actions">
              <button
                className="button button-primary"
                disabled={pending}
                onClick={() => review(request.id, true)}
                type="button"
              >
                Approva account
              </button>
              <button
                className="button button-danger"
                disabled={pending || !reviewNotes[request.id]?.trim()}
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
