import { RoleManager } from "@/components/role-manager";
import { getAdminSession } from "@/lib/admin";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { connection } from "next/server";

export const instant = false;

type UserRole = {
  user_id: string;
  role: string;
  created_at: string;
};

type Profile = {
  id: string;
  display_name: string | null;
};

export default async function UsersPage() {
  await connection();
  const session = await getAdminSession();
  const supabase = await createSupabaseServerClient();
  if (!session || !supabase) {
    return (
      <div className="admin-content">
        <section className="panel empty-state">Accedi con un account amministrativo.</section>
      </div>
    );
  }

  const { data: isSuperAdmin, error: roleError } =
    await supabase.rpc("has_super_admin_role");
  if (roleError) throw roleError;
  if (!isSuperAdmin) {
    return (
    <div className="admin-content">
        <header className="page-heading">
          <div>
            <p className="eyebrow">Autorizzazioni</p>
            <h1>Utenti e ruoli</h1>
          </div>
        </header>
        <section className="panel empty-state">
          Solo un super admin può assegnare o revocare ruoli globali.
        </section>
      </div>
    );
  }

  const [{ data: roles, error: rolesError }, { data: profiles, error: profilesError }] =
    await Promise.all([
      supabase.from("user_roles").select("user_id,role,created_at").order("created_at"),
      supabase.from("profiles").select("id,display_name").order("created_at"),
    ]);
  if (rolesError) throw rolesError;
  if (profilesError) throw profilesError;

  const names = new Map(
    (profiles as Profile[]).map((profile) => [profile.id, profile.display_name]),
  );
  const groupedRoles = (roles as UserRole[]).map((role) => ({
    ...role,
    displayName: names.get(role.user_id) ?? null,
  }));

  return (
    <div className="admin-content">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Autorizzazioni</p>
          <h1>Utenti e ruoli</h1>
          <p className="muted">
            I ruoli globali sono modificabili esclusivamente da un super admin.
          </p>
        </div>
      </header>
      <RoleManager roles={groupedRoles} />
    </div>
  );
}
