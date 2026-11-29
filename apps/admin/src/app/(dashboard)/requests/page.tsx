import { MembershipReview } from "@/components/membership-review";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { connection } from "next/server";

type BusinessInfo = {
  id: string;
  name: string;
  address: string | null;
  status: string;
};

type ProfileInfo = {
  id: string;
  display_name: string | null;
};

export default async function RequestsPage() {
  await connection();
  const supabase = await createSupabaseServerClient();
  if (!supabase) {
    return <section className="panel empty-state">Collega Supabase per consultare le richieste.</section>;
  }

  const { data: memberships, error } = await supabase
    .from("business_memberships")
    .select("id,user_id,business_id,membership_role,created_at")
    .eq("status", "pending")
    .order("created_at");
  if (error) throw error;

  const businessIds = [...new Set(memberships.map((item) => item.business_id))];
  const userIds = [...new Set(memberships.map((item) => item.user_id))];
  const [businessResult, profileResult] = await Promise.all([
    businessIds.length
      ? supabase
          .from("businesses")
          .select("id,name,address,status")
          .in("id", businessIds)
      : Promise.resolve({ data: [] as BusinessInfo[], error: null }),
    userIds.length
      ? supabase.from("profiles").select("id,display_name").in("id", userIds)
      : Promise.resolve({ data: [] as ProfileInfo[], error: null }),
  ]);
  if (businessResult.error) throw businessResult.error;
  if (profileResult.error) throw profileResult.error;

  const businesses = new Map(
    (businessResult.data ?? []).map((business) => [business.id, business]),
  );
  const profiles = new Map(
    (profileResult.data ?? []).map((profile) => [profile.id, profile]),
  );
  const requests = memberships.map((membership) => ({
    id: membership.id,
    userId: membership.user_id,
    role: membership.membership_role,
    createdAt: membership.created_at,
    business: businesses.get(membership.business_id) ?? null,
    profile: profiles.get(membership.user_id) ?? null,
  }));

  return (
    <>
      <header className="page-heading">
        <div>
          <p className="eyebrow">Verifica titolari</p>
          <h1>Richieste in revisione</h1>
          <p className="muted">
            L’approvazione abilita la membership; una nuova scheda inviata
            dall’app viene pubblicata contestualmente.
          </p>
        </div>
      </header>
      <MembershipReview requests={requests} />
    </>
  );
}
