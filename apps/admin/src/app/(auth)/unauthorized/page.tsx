import Link from "next/link";

export default function UnauthorizedPage() {
  return (
    <main className="auth-page">
      <section className="auth-card">
        <p className="eyebrow">Accesso negato</p>
        <h1>Account non autorizzato</h1>
        <p className="muted">
          L’account è autenticato ma non dispone di un ruolo amministrativo.
          Contatta il super admin del progetto.
        </p>
        <Link className="button button-secondary" href="/login">
          Torna all’accesso
        </Link>
      </section>
    </main>
  );
}
