"use server";

import { revalidatePath } from "next/cache";
import { z } from "zod";

import { requireAdmin, requireSuperAdmin } from "@/lib/admin";
import {
  getResourceDefinition,
  isResourceName,
  type ResourceName,
} from "@/lib/resources";

type ActionResult = { error?: string; id?: string; success?: boolean };

const uuidSchema = z.uuid();

function slugify(value: string) {
  return value
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");
}

function buildPayload(
  resource: ResourceName,
  values: Record<string, string>,
) {
  const definition = getResourceDefinition(resource);
  if (!definition) throw new Error("Risorsa non valida.");

  const allowedFields = new Set(definition.fields.map((field) => field.name));
  if (Object.keys(values).some((key) => !allowedFields.has(key))) {
    throw new Error("Il modulo contiene campi non consentiti.");
  }

  const payload: Record<string, unknown> = {};
  for (const field of definition.fields) {
    const raw = values[field.name] ?? "";
    if (field.kind === "checkbox") {
      payload[field.name] = raw === "true";
      continue;
    }

    const value = raw.trim();
    if (!value) {
      if (field.required) {
        throw new Error(`Il campo "${field.label}" è obbligatorio.`);
      }
      payload[field.name] = null;
      continue;
    }

    if (field.kind === "number") {
      const number = Number(value);
      if (!Number.isFinite(number)) {
        throw new Error(`Il campo "${field.label}" deve essere numerico.`);
      }
      payload[field.name] = number;
      continue;
    }

    if (field.kind === "datetime-local") {
      const date = new Date(value);
      if (Number.isNaN(date.getTime())) {
        throw new Error(`Il campo "${field.label}" non contiene una data valida.`);
      }
      payload[field.name] = date.toISOString();
      continue;
    }

    if (
      ["website_url", "contact_url", "source_url"].includes(field.name)
    ) {
      try {
        const url = new URL(value);
        if (url.protocol !== "http:" && url.protocol !== "https:") {
          throw new Error();
        }
      } catch {
        throw new Error(`Il campo "${field.label}" deve essere un URL http(s).`);
      }
    }

    if (field.name === "email" && !z.email().safeParse(value).success) {
      throw new Error('Inserisci un indirizzo email valido.');
    }

    if (field.options && !field.options.some((option) => option.value === value)) {
      throw new Error(`Valore non valido per "${field.label}".`);
    }
    payload[field.name] = value;
  }

  const name = values.name ?? values.title;
  if (allowedFields.has("slug") && name) {
    payload.slug = slugify(name);
  }
  if (
    resource === "services" &&
    values.status === "published" &&
    (!values.source_url?.trim() || !values.verified_at?.trim())
  ) {
    throw new Error(
      "Per pubblicare un servizio indica la fonte e la data di verifica.",
    );
  }
  return payload;
}

export async function saveResource(
  resourceInput: string,
  idInput: string | null,
  valuesInput: Record<string, string>,
  eventCategoryIdsInput: string[] = [],
): Promise<ActionResult> {
  if (!isResourceName(resourceInput)) return { error: "Risorsa non valida." };
  const id = idInput ? uuidSchema.safeParse(idInput) : null;
  if (idInput && !id?.success) return { error: "Identificativo non valido." };
  const values = z.record(z.string(), z.string()).safeParse(valuesInput);
  if (!values.success) return { error: "Dati del modulo non validi." };
  const eventCategoryIds = z.array(uuidSchema).safeParse(eventCategoryIdsInput);
  if (!eventCategoryIds.success) return { error: "Categorie evento non valide." };

  try {
    const { supabase } = await requireAdmin();
    const definition = getResourceDefinition(resourceInput);
    if (!definition) return { error: "Risorsa non valida." };
    const payload = buildPayload(resourceInput, values.data);
    const table = definition.table;

    let savedId: string;
    if (id?.success) {
      const { data, error } = await supabase
        .from(table)
        .update(payload)
        .eq("id", id.data)
        .select("id")
        .single();
      if (error) throw error;
      savedId = String(data.id);
    } else {
      const { data, error } = await supabase
        .from(table)
        .insert(payload)
        .select("id")
        .single();
      if (error) throw error;
      savedId = String(data.id);
    }

    if (resourceInput === "events") {
      const { error } = await supabase.rpc("replace_event_categories", {
        target_event_id: savedId,
        target_category_ids: eventCategoryIds.data,
      });
      if (error) throw error;
    }

    revalidatePath(
      resourceInput === "business-hours" ? "/businesses" : `/${resourceInput}`,
    );
    revalidatePath("/dashboard");
    return { success: true, id: savedId };
  } catch (error) {
    console.error("CutroGo admin resource save failed", error);
    return { error: "Salvataggio non riuscito. Controlla i campi e riprova." };
  }
}

export async function deleteResource(
  resourceInput: string,
  idInput: string,
): Promise<ActionResult> {
  if (!isResourceName(resourceInput) || !uuidSchema.safeParse(idInput).success) {
    return { error: "Richiesta non valida." };
  }

  try {
    const { supabase } = await requireAdmin();
    const definition = getResourceDefinition(resourceInput);
    if (!definition) return { error: "Risorsa non valida." };
    const { error } = await supabase.from(definition.table).delete().eq("id", idInput);
    if (error) throw error;

    revalidatePath(
      resourceInput === "business-hours" ? "/businesses" : `/${resourceInput}`,
    );
    revalidatePath("/dashboard");
    return { success: true };
  } catch (error) {
    console.error("CutroGo admin resource delete failed", error);
    return { error: "Eliminazione non riuscita. Verifica i collegamenti del record." };
  }
}

export async function reviewBusinessRequest(
  membershipIdInput: string,
  approve: boolean,
  reviewNoteInput: string,
): Promise<ActionResult> {
  const membershipId = uuidSchema.safeParse(membershipIdInput);
  const reviewNote = z.string().trim().max(1000).safeParse(reviewNoteInput);
  if (!membershipId.success || typeof approve !== "boolean" || !reviewNote.success || (!approve && !reviewNote.data)) {
    return { error: "Richiesta non valida." };
  }

  try {
    const { supabase } = await requireAdmin();
    const { error } = await supabase.rpc("review_business_membership_with_note", {
      target_membership_id: membershipId.data,
      approve,
      decision_note: reviewNote.data || null,
    });
    if (error) throw error;
    revalidatePath("/requests");
    revalidatePath("/businesses");
    revalidatePath("/dashboard");
    return { success: true };
  } catch (error) {
    console.error("CutroGo membership review failed", error);
    return { error: "La revisione non è riuscita. Ricarica la pagina e riprova." };
  }
}

export async function reviewAccountTypeRequest(
  requestIdInput: string,
  approve: boolean,
  reviewNoteInput: string,
): Promise<ActionResult> {
  const requestId = uuidSchema.safeParse(requestIdInput);
  const reviewNote = z.string().trim().max(1000).safeParse(reviewNoteInput);
  if (
    !requestId.success ||
    typeof approve !== "boolean" ||
    !reviewNote.success ||
    (!approve && !reviewNote.data)
  ) {
    return { error: "Richiesta non valida." };
  }

  try {
    const { supabase } = await requireAdmin();
    const { error } = await supabase.rpc(
      "review_account_type_change_request",
      {
        target_request_id: requestId.data,
        approve,
        decision_note: reviewNote.data || null,
      },
    );
    if (error) throw error;
    revalidatePath("/account-requests");
    revalidatePath("/requests");
    revalidatePath("/dashboard");
    return { success: true };
  } catch (error) {
    console.error("CutroGo account type request review failed", error);
    return { error: "La revisione non è riuscita. Ricarica e riprova." };
  }
}

export async function setUserRole(
  userIdInput: string,
  roleInput: string,
  enabled: boolean,
): Promise<ActionResult> {
  const userId = uuidSchema.safeParse(userIdInput);
  const role = z.enum(["super_admin", "admin", "editor"]).safeParse(roleInput);
  if (!userId.success || !role.success || typeof enabled !== "boolean") {
    return { error: "Dati del ruolo non validi." };
  }

  try {
    const { supabase, user } = await requireSuperAdmin();
    if (!enabled && role.data === "super_admin" && user.id === userId.data) {
      const { count, error } = await supabase
        .from("user_roles")
        .select("user_id", { count: "exact", head: true })
        .eq("role", "super_admin");
      if (error) throw error;
      if ((count ?? 0) <= 1) {
        return { error: "Non puoi rimuovere l’ultimo ruolo super admin." };
      }
    }

    const query = supabase.from("user_roles");
    const result = enabled
      ? await query.insert({ user_id: userId.data, role: role.data })
      : await query
          .delete()
          .eq("user_id", userId.data)
          .eq("role", role.data);
    if (result.error) throw result.error;
    revalidatePath("/users");
    return { success: true };
  } catch (error) {
    console.error("CutroGo role update failed", error);
    return { error: "Modifica ruolo non riuscita. Solo un super admin può farlo." };
  }
}
