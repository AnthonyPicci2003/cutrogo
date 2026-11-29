import { Suspense } from "react";
import { redirect } from "next/navigation";
import { connection } from "next/server";

import { createSupabaseServerClient } from "@/lib/supabase/server";

export default function HomePage() {
  return (
    <Suspense fallback={<main className="auth-page">Caricamento…</main>}>
      <HomeRedirect />
    </Suspense>
  );
}

async function HomeRedirect(): Promise<never> {
  await connection();
  const supabase = await createSupabaseServerClient();
  if (!supabase) redirect("/login");

  const { data, error } = await supabase.auth.getUser();
  if (error && error.name !== "AuthSessionMissingError") throw error;
  redirect(data.user ? "/dashboard" : "/login");
}
