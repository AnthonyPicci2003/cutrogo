"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";

import { setUserRole } from "@/app/actions/resources";

type RoleRecord = {
  user_id: string;
  role: string;
  created_at: string;
  displayName: string | null;
};

export function RoleManager({ roles }: { roles: RoleRecord[] }) {
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [message, setMessage] = useState("");

  function submit(formData: FormData) {
    const userId = String(formData.get("user_id") ?? "").trim();
    const role = String(formData.get("role") ?? "");
    setMessage("");
    startTransition(() => {
      void setUserRole(userId, role, true).then((result) => {
        setMessage(result.error ?? "Ruolo assegnato.");
        if (!result.error) router.refresh();
      });
    });
  }

  function remove(userId: string, role: string) {
    if (!window.confirm(`Revocare il ruolo ${role} a questo utente?`)) return;
    setMessage("");
    startTransition(() => {
      void setUserRole(userId, role, false).then((result) => {
        setMessage(result.error ?? "Ruolo revocato.");
        if (!result.error) router.refresh();
      });
    });
  }

  return (
    <>
      <section className="panel users-form resource-form-editor">
        <div className="resource-form-heading">
          <p className="eyebrow">Gestione autorizzazioni</p>
          <h2>Assegna un ruolo</h2>
          <p className="muted">
            Inserisci l’UUID dell’account Supabase. Non usare dati di sessione o
            ruoli inviati dal client come prova di autorizzazione.
          </p>
        </div>
        <form action={submit} className="resource-fields-grid role-assignment-form">
          <label className="field">
            ID utente
            <input name="user_id" placeholder="UUID dell’utente" required />
          </label>
          <label className="field">
            Ruolo
            <select name="role" defaultValue="editor">
              <option value="editor">Editor</option>
              <option value="admin">Admin</option>
              <option value="super_admin">Super admin</option>
            </select>
          </label>
          <div className="role-assignment-action">
            <button className="button button-primary" disabled={pending} type="submit">
              Assegna ruolo
            </button>
          </div>
        </form>
        {message && <p className="alert resource-form-message">{message}</p>}
      </section>
      <section className="panel resource-list">
        <div className="resource-list-header">
          <strong>Ruoli assegnati</strong>
        </div>
        {roles.length === 0 ? (
          <div className="empty-state">Nessun ruolo globale configurato.</div>
        ) : (
          <div className="table-scroll">
            <table>
              <thead>
                <tr>
                  <th>Utente</th>
                  <th>Ruolo</th>
                  <th>Data assegnazione</th>
                  <th aria-label="Azioni" />
                </tr>
              </thead>
              <tbody>
                {roles.map((item) => (
                  <tr key={`${item.user_id}-${item.role}`}>
                    <td>
                      <strong>{item.displayName || "Utente"}</strong>
                      <div className="muted tiny">{item.user_id}</div>
                    </td>
                    <td>{item.role}</td>
                    <td>{new Date(item.created_at).toLocaleDateString("it-IT")}</td>
                    <td>
                      <button
                        className="text-button text-button-danger"
                        disabled={pending}
                        onClick={() => remove(item.user_id, item.role)}
                        type="button"
                      >
                        Revoca
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </>
  );
}
