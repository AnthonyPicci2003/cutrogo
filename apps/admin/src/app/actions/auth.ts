"use server";

import { z } from "zod";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";

import { createSupabaseServerClient } from "@/lib/supabase/server";

const credentialsSchema = z.object({
  email: z.email().trim(),
  password: z.string().min(8),
});

export async function signIn(formData: FormData) {
  const credentials = credentialsSchema.safeParse({
    email: formData.get("email"),
    password: formData.get("password"),
  });
  if (!credentials.success) {
    redirect("/login?error=Inserisci%20email%20e%20password%20validi.");
  }

  const supabase = await createSupabaseServerClient();
  if (!supabase) redirect("/login?error=Supabase%20non%20configurato.");

  const { error } = await supabase.auth.signInWithPassword(credentials.data);
  if (error) {
    redirect("/login?error=Credenziali%20non%20valide%20o%20account%20non%20autorizzato.");
  }

  revalidatePath("/", "layout");
  redirect("/dashboard");
}

export async function signOut() {
  const supabase = await createSupabaseServerClient();
  if (!supabase) redirect("/login");

  const { error } = await supabase.auth.signOut();
  if (error) throw error;
  revalidatePath("/", "layout");
  redirect("/login");
}
