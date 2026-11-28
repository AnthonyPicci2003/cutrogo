import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return Response.json(
      { error: "Method not allowed." },
      { status: 405, headers: corsHeaders },
    );
  }

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return Response.json(
      { error: "Authentication required." },
      { status: 401, headers: corsHeaders },
    );
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    console.error("Delete-account function is missing Supabase environment.");
    return Response.json(
      { error: "Account deletion is temporarily unavailable." },
      { status: 500, headers: corsHeaders },
    );
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data, error: authError } = await userClient.auth.getUser();
  if (authError || !data.user) {
    return Response.json(
      { error: "Invalid session." },
      { status: 401, headers: corsHeaders },
    );
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { error: pendingBusinessError } = await adminClient
    .from("businesses")
    .delete()
    .eq("created_by", data.user.id)
    .eq("status", "pending");
  if (pendingBusinessError) {
    console.error("Could not remove pending business requests", pendingBusinessError);
    return Response.json(
      { error: "Unable to remove pending business requests." },
      { status: 500, headers: corsHeaders },
    );
  }

  const { error: deleteUserError } = await adminClient.auth.admin.deleteUser(
    data.user.id,
  );
  if (deleteUserError) {
    console.error("Could not delete the authenticated user", deleteUserError);
    return Response.json(
      { error: "Account deletion failed. Contact support." },
      { status: 500, headers: corsHeaders },
    );
  }

  return Response.json({ success: true }, { headers: corsHeaders });
});
