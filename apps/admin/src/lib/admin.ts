import { redirect } from "next/navigation";

import { createSupabaseServerClient } from "@/lib/supabase/server";

export async function getAdminSession() {
  const supabase = await createSupabaseServerClient();
  if (!supabase) return null;

  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError && userError.name !== "AuthSessionMissingError") {
    throw userError;
  }
  if (!userData.user) return null;

  const { data: isAdmin, error: roleError } =
    await supabase.rpc("has_admin_role");
  if (roleError) throw roleError;

  return isAdmin ? { supabase, user: userData.user } : null;
}

export async function requireAdmin() {
  const session = await getAdminSession();
  if (!session) throw new Error("Accesso amministratore richiesto.");
  return session;
}

export async function requireSuperAdmin() {
  const { supabase, user } = await requireAdmin();
  const { data: isSuperAdmin, error } = await supabase.rpc(
    "has_super_admin_role",
  );
  if (error) throw error;
  if (!isSuperAdmin) throw new Error("È richiesto il ruolo super admin.");
  return { supabase, user };
}

export async function requireAdminPage() {
  const supabase = await createSupabaseServerClient();
  if (!supabase) return { state: "unconfigured" as const };

  const { data: userData, error: userError } = await supabase.auth.getUser();
  if (userError && userError.name !== "AuthSessionMissingError") {
    throw userError;
  }
  if (!userData.user) redirect("/login");

  const { data: isAdmin, error: roleError } =
    await supabase.rpc("has_admin_role");
  if (roleError) throw roleError;
  if (!isAdmin) redirect("/unauthorized");

  return { state: "authorized" as const, user: userData.user };
}
