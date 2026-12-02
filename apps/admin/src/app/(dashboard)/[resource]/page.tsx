import { notFound, redirect } from "next/navigation";
import { connection } from "next/server";

import { ResourceManager } from "@/components/resource-manager";
import {
  getResourceDefinition,
  type ResourceOption,
} from "@/lib/resources";
import { createSupabaseServerClient } from "@/lib/supabase/server";

type ResourcePageProps = {
  params: Promise<{ resource: string }>;
};

const sourceTables: Record<string, { table: string }> = {
  municipalities: { table: "municipalities" },
  "business-categories": {
    table: "business_categories",
  },
  "event-categories": { table: "event_categories" },
  businesses: { table: "businesses" },
};

export const instant = false;

export default async function ResourcePage({ params }: ResourcePageProps) {
  await connection();
  const { resource } = await params;
  if (resource === "business-hours") redirect("/businesses");
  const definition = getResourceDefinition(resource);
  if (!definition) notFound();

  const supabase = await createSupabaseServerClient();
  if (!supabase) {
    return (
      <div className="admin-content">
        <section className="panel empty-state">
          Collega Supabase per gestire i contenuti.
        </section>
      </div>
    );
  }

  const selectedFields = new Set([
    "id",
    ...definition.fields.map((field) => field.name),
    ...(definition.hasUpdatedAt ? ["updated_at"] : []),
  ]);
  const { data: rows, error } = await supabase
    .from(definition.table)
    .select([...selectedFields].join(","))
    .order(definition.orderField)
    .order("id")
    .range(0, 99);
  if (error) throw error;
  const records = (rows ?? []).map((row) =>
    Object.fromEntries(
      Object.entries(row).filter(([field]) => selectedFields.has(field)),
    ),
  );

  const sourceNames = [
    ...new Set(
      definition.fields
        .map((field) => field.source)
        .filter((source): source is string => Boolean(source)),
    ),
  ];
  if (resource === "businesses") sourceNames.push("businesses");
  const options: Record<string, ResourceOption[]> = {};
  for (const source of sourceNames) {
    const sourceDefinition = sourceTables[source];
    if (!sourceDefinition) continue;
    const { data, error: sourceError } = await supabase
      .from(sourceDefinition.table)
      .select("id,name")
      .limit(500);
    if (sourceError) throw sourceError;
    options[source] = (data ?? []).map((row) => ({
      value: String(row.id),
      label: String(row.name),
    }));
  }

  let eventCategoriesByEvent: Record<string, string[]> = {};
  let businessHours: Record<string, unknown>[] = [];
  let businessHoursHasMore = false;
  if (resource === "businesses") {
    const { data: hours, error: hoursError } = await supabase
      .from("business_hours")
      .select("id,business_id,weekday,opens_at,closes_at,is_closed")
      .order("business_id")
      .order("weekday")
      .order("id")
      .order("id")
      .range(0, 499);
    if (hoursError) throw hoursError;
    businessHours = (hours ?? []) as Record<string, unknown>[];
    businessHoursHasMore = businessHours.length === 500;
  }

  if (resource === "events") {
    const { data, error: linksError } = await supabase
      .from("event_category_links")
      .select("event_id,category_id");
    if (linksError) throw linksError;
    eventCategoriesByEvent = (data ?? []).reduce<Record<string, string[]>>(
      (result, link) => {
        result[link.event_id] ??= [];
        result[link.event_id].push(link.category_id);
        return result;
      },
      {},
    );
    if (!options["event-categories"]) {
      const { data: categories, error: categoriesError } = await supabase
        .from("event_categories")
        .select("id,name")
        .eq("is_active", true);
      if (categoriesError) throw categoriesError;
      options["event-categories"] = (categories ?? []).map((category) => ({
        value: String(category.id),
        label: String(category.name),
      }));
    }
  }

  return (
    <div className="admin-content">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Catalogo CutroGo</p>
          <h1>{definition.title}</h1>
          <p className="muted">
            {resource === "businesses"
              ? "Gestisci le attività e i relativi orari di apertura in un unico spazio."
              : "Crea, aggiorna e pubblica contenuti collegati al backend."}
          </p>
        </div>
      </header>
      <ResourceManager
        key={`${resource}-${records.map((record) => `${record.id}:${record.updated_at ?? ""}`).join(",")}-${JSON.stringify(eventCategoriesByEvent)}-${JSON.stringify(businessHours)}`}
        resource={resource}
        records={records ?? []}
        options={options}
        eventCategoriesByEvent={eventCategoriesByEvent}
        businessHours={businessHours}
        businessHoursHasMore={businessHoursHasMore}
      />
    </div>
  );
}
