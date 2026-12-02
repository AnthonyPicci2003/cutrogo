"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState, useTransition } from "react";

import { deleteResource, saveResource } from "@/app/actions/resources";
import { AddressSearchInput } from "@/components/address-search-input";
import {
  getResourceDefinition,
  isResourceName,
  labelForStatus,
  type ResourceField,
  type ResourceName,
  type ResourceOption,
} from "@/lib/resources";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";

type ResourceRecord = Record<string, unknown>;

type ResourceManagerProps = {
  resource: string;
  records: ResourceRecord[];
  options: Record<string, ResourceOption[]>;
  eventCategoriesByEvent: Record<string, string[]>;
  businessHours?: ResourceRecord[];
  businessHoursHasMore?: boolean;
};

const uploadBuckets: Partial<Record<ResourceName, string>> = {
  businesses: "business-media",
  events: "event-media",
  places: "place-media",
  services: "service-media",
};

type EditorSection = {
  title: string;
  description: string;
  fields: readonly string[];
  columns: 2 | 3;
  includeCategories?: boolean;
};

type ResourceEditorCopy = {
  eyebrow: string;
  title: string;
  description: string;
  createAction: string;
  addAction: string;
  itemLabel: string;
  itemLabelPlural: string;
};

const editorCopy: Record<ResourceName, ResourceEditorCopy> = {
  businesses: {
    eyebrow: "Nuova attività",
    title: "Crea attività",
    description: "Compila i dati essenziali della scheda. I campi contrassegnati con * sono obbligatori.",
    createAction: "Crea attività",
    addAction: "Nuova attività",
    itemLabel: "attività",
    itemLabelPlural: "attività",
  },
  "business-categories": {
    eyebrow: "Nuova categoria",
    title: "Crea categoria attività",
    description: "Definisci il nome, l’ordine e la visibilità della categoria.",
    createAction: "Crea categoria",
    addAction: "Nuova categoria",
    itemLabel: "categoria",
    itemLabelPlural: "categorie",
  },
  events: {
    eyebrow: "Nuovo evento",
    title: "Crea evento",
    description: "Organizza i dettagli in pochi passaggi. I campi contrassegnati con * sono obbligatori.",
    createAction: "Crea evento",
    addAction: "Nuovo evento",
    itemLabel: "evento",
    itemLabelPlural: "eventi",
  },
  "event-categories": {
    eyebrow: "Nuova categoria",
    title: "Crea categoria evento",
    description: "Definisci il nome, l’ordine e la visibilità della categoria.",
    createAction: "Crea categoria",
    addAction: "Nuova categoria",
    itemLabel: "categoria",
    itemLabelPlural: "categorie",
  },
  places: {
    eyebrow: "Nuovo luogo",
    title: "Crea luogo",
    description: "Raccogli in modo chiaro le informazioni necessarie per visitare il luogo.",
    createAction: "Crea luogo",
    addAction: "Nuovo luogo",
    itemLabel: "luogo",
    itemLabelPlural: "luoghi",
  },
  services: {
    eyebrow: "Nuovo servizio utile",
    title: "Crea servizio utile",
    description: "Organizza i riferimenti pratici e le informazioni di verifica del servizio.",
    createAction: "Crea servizio utile",
    addAction: "Nuovo servizio utile",
    itemLabel: "servizio",
    itemLabelPlural: "servizi",
  },
  "business-hours": {
    eyebrow: "Nuovi orari",
    title: "Aggiungi orario",
    description: "Collega un’attività al giorno e agli orari di apertura corretti.",
    createAction: "Aggiungi orario",
    addAction: "Nuovo orario",
    itemLabel: "orario",
    itemLabelPlural: "orari",
  },
};

const editorSections: Record<ResourceName, readonly EditorSection[]> = {
  businesses: [
    {
      title: "Informazioni principali",
      description: "Dai un nome chiaro alla scheda e collegala al comune e alla categoria corretti.",
      fields: ["name", "municipality_id", "category_id"],
      columns: 3,
    },
    {
      title: "Presentazione",
      description: "Descrivi in modo semplice cosa offre l’attività.",
      fields: ["short_description", "description"],
      columns: 2,
    },
    {
      title: "Sede e contatti",
      description: "Aggiungi i riferimenti utili per raggiungere e contattare l’attività.",
      fields: ["address", "phone", "email", "website_url", "whatsapp_number"],
      columns: 3,
    },
    {
      title: "Logo e pubblicazione",
      description: "Scegli un’immagine riconoscibile e imposta lo stato della scheda.",
      fields: ["logo_path", "status"],
      columns: 2,
    },
  ],
  events: [
    {
      title: "Informazioni evento",
      description: "Inserisci il titolo, il comune e una descrizione chiara dell’iniziativa.",
      fields: ["title", "municipality_id", "summary", "description"],
      columns: 2,
      includeCategories: true,
    },
    {
      title: "Data e luogo",
      description: "Indica quando si svolge l’evento e come raggiungere la sede.",
      fields: ["starts_at", "ends_at", "venue_name", "address"],
      columns: 2,
    },
    {
      title: "Organizzazione e costi",
      description: "Aggiungi un referente e le informazioni per partecipare.",
      fields: ["organizer_name", "contact_url", "price_label"],
      columns: 3,
    },
    {
      title: "Locandina e pubblicazione",
      description: "Completa la scheda con l’immagine e lo stato di visibilità.",
      fields: ["cover_path", "status"],
      columns: 2,
    },
  ],
  places: [
    {
      title: "Informazioni principali",
      description: "Dai un nome chiaro al luogo e descrivine il valore per chi visita Cutro.",
      fields: ["name", "municipality_id", "description"],
      columns: 2,
    },
    {
      title: "Posizione e contatti",
      description: "Indica dove si trova il luogo e aggiungi un riferimento online.",
      fields: ["address", "website_url"],
      columns: 2,
    },
    {
      title: "Immagine e pubblicazione",
      description: "Scegli un’immagine rappresentativa e imposta la visibilità della scheda.",
      fields: ["cover_path", "status"],
      columns: 2,
    },
  ],
  services: [
    {
      title: "Informazioni servizio",
      description: "Identifica il servizio, il comune di riferimento e la categoria.",
      fields: ["title", "municipality_id", "category", "description"],
      columns: 2,
    },
    {
      title: "Contatti e sede",
      description: "Aggiungi i riferimenti utili per contattare o raggiungere il servizio.",
      fields: ["phone", "website_url", "address"],
      columns: 2,
    },
    {
      title: "Fonte, verifica e pubblicazione",
      description: "Indica la fonte, la data di verifica e lo stato di pubblicazione.",
      fields: ["source_url", "verified_at", "image_path", "status"],
      columns: 2,
    },
  ],
  "business-categories": [
    {
      title: "Identità della categoria",
      description: "Scegli un nome chiaro e aggiungi una breve descrizione.",
      fields: ["name", "description"],
      columns: 2,
    },
    {
      title: "Ordine e visibilità",
      description: "Imposta la posizione nell’elenco e scegli se renderla disponibile.",
      fields: ["sort_order", "is_active"],
      columns: 2,
    },
  ],
  "event-categories": [
    {
      title: "Identità della categoria",
      description: "Scegli un nome riconoscibile per gli eventi.",
      fields: ["name"],
      columns: 2,
    },
    {
      title: "Ordine e visibilità",
      description: "Imposta la posizione nell’elenco e scegli se renderla disponibile.",
      fields: ["sort_order", "is_active"],
      columns: 2,
    },
  ],
  "business-hours": [
    {
      title: "Attività e giorno",
      description: "Seleziona l’attività e il giorno a cui si riferiscono gli orari.",
      fields: ["business_id", "weekday"],
      columns: 2,
    },
    {
      title: "Orari di apertura",
      description: "Indica l’orario di apertura e chiusura oppure segna l’attività come chiusa.",
      fields: ["opens_at", "closes_at", "is_closed"],
      columns: 3,
    },
  ],
};

function createUploadId() {
  if (typeof crypto.randomUUID === "function") {
    return crypto.randomUUID();
  }

  const bytes = crypto.getRandomValues(new Uint8Array(16));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = Array.from(bytes, (byte) => byte.toString(16).padStart(2, "0")).join("");

  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
}

function valueForField(
  field: ResourceField,
  record: ResourceRecord | null,
  options: Record<string, ResourceOption[]>,
) {
  const value = record?.[field.name];
  if (value !== undefined && value !== null) {
    if (field.kind === "datetime-local") {
      const date = new Date(String(value));
      if (!Number.isNaN(date.getTime())) {
        const localOffset = date.getTimezoneOffset() * 60_000;
        return new Date(date.getTime() - localOffset).toISOString().slice(0, 16);
      }
    }
    if (field.kind === "time") return String(value).slice(0, 5);
    return String(value);
  }
  if (field.kind === "checkbox") {
    return field.name === "is_active" ? "true" : "false";
  }
  return field.options?.[0]?.value ?? options[field.source ?? ""]?.[0]?.value ?? "";
}

export function ResourceManager({
  resource,
  records,
  options,
  eventCategoriesByEvent,
  businessHours = [],
  businessHoursHasMore = false,
}: ResourceManagerProps) {
  const [showBusinessHours, setShowBusinessHours] = useState(false);
  const isBusinessManager = resource === "businesses";
  const managedResource =
    isBusinessManager && showBusinessHours ? "business-hours" : resource;
  const definition = getResourceDefinition(managedResource);
  const defaultPlaceMunicipalityId =
    resource === "places"
      ? options.municipalities?.find(
          (municipality) =>
            municipality.label.trim().toLocaleLowerCase("it-IT") === "cutrofiano",
        )?.value ??
        options.municipalities?.[0]?.value ??
        ""
      : "";
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [editing, setEditing] = useState<ResourceRecord | null>(null);
  const [values, setValues] = useState<Record<string, string>>(
    (): Record<string, string> =>
      resource === "places"
        ? { municipality_id: defaultPlaceMunicipalityId }
        : {},
  );
  const [eventCategoryIds, setEventCategoryIds] = useState<string[]>([]);
  const [message, setMessage] = useState("");
  const [messageIsError, setMessageIsError] = useState(false);
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [loadedRecords, setLoadedRecords] = useState(records);
  const [loadedBusinessHours, setLoadedBusinessHours] = useState(businessHours);
  const [loadedEventCategories, setLoadedEventCategories] = useState(eventCategoriesByEvent);
  const [hasMoreRecords, setHasMoreRecords] = useState(records.length === 100);
  const [hasMoreBusinessHours, setHasMoreBusinessHours] = useState(businessHoursHasMore);
  const [loadingMoreRecords, setLoadingMoreRecords] = useState(false);
  const [eventFilter, setEventFilter] = useState("all");
  const [currentTime, setCurrentTime] = useState(0);

  useEffect(() => {
    const frame = window.requestAnimationFrame(() => {
      setCurrentTime(Date.now());
    });

    return () => window.cancelAnimationFrame(frame);
  }, []);

  if (!definition) return null;
  const fields = definition.fields;
  const isEventList = managedResource === "events";
  const isBusinessHours = managedResource === "business-hours";
  const resourceName = isResourceName(managedResource) ? managedResource : null;
  const resourceCopy = resourceName ? editorCopy[resourceName] : null;
  const activeEditorSections = resourceName ? editorSections[resourceName] : null;
  const isEditor = activeEditorSections !== null;
  const isWideForm = isEditor;
  const currentRecords = isBusinessHours ? loadedBusinessHours : loadedRecords;
  const businessNames = new Map(
    (options.businesses ?? []).map((business) => [
      business.value,
      business.label,
    ]),
  );
  const now = currentTime;
  const matchingRecords = currentRecords.filter((record) => {
    const status = String(record.status ?? "");
    const startsAt = new Date(String(record.starts_at ?? "")).getTime();
    const isPast = Number.isFinite(startsAt) && startsAt < now;
    const matchesEventFilter =
      eventFilter === "all" ||
      (eventFilter === "draft" && status === "draft") ||
      (eventFilter === "published" && status === "published") ||
      (eventFilter === "past" && isPast);
    const matchesStatusFilter = statusFilter === "all" || status === statusFilter;
    const query = search.trim().toLocaleLowerCase("it-IT");
    const searchableText = isEventList
      ? [record.title, record.venue_name, record.address, record.summary]
          .map((value) => String(value ?? ""))
          .join(" ")
      : isBusinessHours
        ? [
            businessNames.get(String(record.business_id)),
            weekdayLabel(record.weekday),
            record.opens_at,
            record.closes_at,
          ]
            .map((value) => String(value ?? ""))
            .join(" ")
      : Object.values(record)
          .map((value) => String(value ?? ""))
          .join(" ");

    return (
      matchesEventFilter &&
      matchesStatusFilter &&
      (!query || searchableText.toLocaleLowerCase("it-IT").includes(query))
    );
  });
  const visibleRecords = isEventList
    ? [...matchingRecords].sort((first, second) => {
        const firstDate = new Date(String(first.starts_at ?? "")).getTime();
        const secondDate = new Date(String(second.starts_at ?? "")).getTime();
        const firstPast = firstDate < now;
        const secondPast = secondDate < now;
        if (firstPast !== secondPast) return firstPast ? 1 : -1;
        return firstPast ? secondDate - firstDate : firstDate - secondDate;
      })
    : isBusinessHours
      ? [...matchingRecords].sort((first, second) => {
          const firstBusiness =
            businessNames.get(String(first.business_id)) ?? "";
          const secondBusiness =
            businessNames.get(String(second.business_id)) ?? "";
          return (
            firstBusiness.localeCompare(secondBusiness, "it-IT") ||
            Number(first.weekday) - Number(second.weekday)
          );
        })
    : matchingRecords;
  const eventFilterCounts = {
    all: currentRecords.length,
    draft: currentRecords.filter((record) => record.status === "draft").length,
    published: currentRecords.filter((record) => record.status === "published").length,
    past: currentRecords.filter((record) => {
      const startsAt = new Date(String(record.starts_at ?? "")).getTime();
      return Number.isFinite(startsAt) && startsAt < now;
    }).length,
  };

  function changeBusinessView(showHours: boolean) {
    setShowBusinessHours(showHours);
    setEditing(null);
    setValues({});
    setMessage("");
    setMessageIsError(false);
    setSearch("");
    setEventCategoryIds([]);
    setEventFilter("all");
  }

  async function loadMoreRecords() {
    const hasMore = isBusinessHours ? hasMoreBusinessHours : hasMoreRecords;
    if (loadingMoreRecords || !hasMore || !definition) return;
    const client = createSupabaseBrowserClient();
    if (!client) {
      setMessage("Sessione Supabase non disponibile. Accedi di nuovo e riprova.");
      setMessageIsError(true);
      return;
    }
    setLoadingMoreRecords(true);
    try {
      const offset = isBusinessHours ? loadedBusinessHours.length : loadedRecords.length;
      const query = isBusinessHours
        ? client
            .from("business_hours")
            .select("id,business_id,weekday,opens_at,closes_at,is_closed")
            .order("business_id")
            .order("weekday")
            .order("id")
            .range(offset, offset + 499)
        : client
            .from(definition.table)
            .select([...new Set(["id", ...definition.fields.map((field) => field.name), "updated_at"])].join(","))
            .order(definition.orderField)
            .order("id")
            .range(offset, offset + 99);
      const { data, error } = await query;
      if (error) throw error;
      const page = (data ?? []) as unknown as ResourceRecord[];
      if (isBusinessHours) {
        setLoadedBusinessHours((current) => [...current, ...page]);
        setHasMoreBusinessHours(page.length === 500);
      } else {
        setLoadedRecords((current) => [...current, ...page]);
        setHasMoreRecords(page.length === 100);
      }
      if (managedResource === "events" && page.length) {
        const { data: links, error: linksError } = await client
          .from("event_category_links")
          .select("event_id,category_id")
          .in("event_id", page.map((record) => String(record.id)));
        if (linksError) throw linksError;
        setLoadedEventCategories((current) => {
          const next = { ...current };
          for (const link of links ?? []) {
            const eventId = String(link.event_id);
            next[eventId] = [...(next[eventId] ?? []), String(link.category_id)];
          }
          return next;
        });
      }
    } catch (error) {
      setMessage("Caricamento dei record successivi non riuscito.");
      setMessageIsError(true);
      console.error("CutroGo admin pagination failed", error);
    } finally {
      setLoadingMoreRecords(false);
    }
  }

  function startCreate() {
    setEditing(null);
    setValues(
      Object.fromEntries(
        fields.map((field) => [
          field.name,
          field.kind === "checkbox"
            ? field.name === "is_active"
              ? "true"
              : "false"
            : field.name === "municipality_id" && resource === "places"
              ? defaultPlaceMunicipalityId
              : field.options?.[0]?.value ??
                options[field.source ?? ""]?.[0]?.value ??
                "",
        ]),
      ),
    );
    setMessage("");
    setMessageIsError(false);
    setEventCategoryIds([]);
  }

  function startEdit(record: ResourceRecord) {
    setEditing(record);
    setValues(
      Object.fromEntries(
        fields.map((field) => [
          field.name,
          valueForField(field, record, options),
        ]),
      ),
    );
    setMessage("");
    setMessageIsError(false);
    setEventCategoryIds(loadedEventCategories[String(record.id)] ?? []);
  }

  function handleSave(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (
      values.status === "archived" &&
      editing?.status !== "archived" &&
      !window.confirm("Archiviare questo contenuto? Non sarà più visibile nell’app pubblica.")
    ) {
      return;
    }
    if (
      isBusinessHours &&
      values.is_closed !== "true" &&
      values.opens_at >= values.closes_at
    ) {
      setMessage("L’orario di chiusura deve essere successivo all’apertura.");
      setMessageIsError(true);
      return;
    }

    startTransition(() => {
      void saveResource(
        managedResource,
        editing?.id ? String(editing.id) : null,
        values,
        eventCategoryIds,
      ).then((result) => {
        if (result.error) {
          setMessage(result.error);
          setMessageIsError(true);
          return;
        }
        setMessage("Modifiche salvate.");
        setMessageIsError(false);
        setEditing(null);
        setValues({});
        setEventCategoryIds([]);
        router.refresh();
      });
    });
  }

  function handleDelete(record: ResourceRecord) {
    const recordName = String(record.name ?? record.title ?? "questo record");
    if (
      !record.id ||
      !window.confirm(`Eliminare definitivamente “${recordName}”? I collegamenti dipendenti possono essere rimossi.`)
    ) {
      return;
    }
    startTransition(() => {
      void deleteResource(managedResource, String(record.id)).then((result) => {
        setMessage(result.error ?? "Record eliminato.");
        setMessageIsError(Boolean(result.error));
        router.refresh();
      });
    });
  }

  async function uploadImage(field: ResourceField, file: File) {
    const recordId = editing?.id;
    const bucket = uploadBuckets[managedResource as ResourceName];
    const client = createSupabaseBrowserClient();
    if (!recordId || !bucket || !client) {
      setMessage("Salva prima il record e configura la sessione Supabase.");
      setMessageIsError(true);
      return;
    }
    if (!file.type.startsWith("image/") || file.size > 10 * 1024 * 1024) {
      setMessage("Carica un’immagine valida di massimo 10 MB.");
      setMessageIsError(true);
      return;
    }

    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, "-");
    const path = `${recordId}/${createUploadId()}-${safeName}`;
    const { error } = await client.storage.from(bucket).upload(path, file);
    if (error) {
      setMessage("Upload non riuscito. Verifica le policy Storage e riprova.");
      setMessageIsError(true);
      console.error("CutroGo admin media upload failed", error);
      return;
    }
    setValues((current) => ({ ...current, [field.name]: path }));
    setMessage("Immagine caricata. Salva il modulo per associare il percorso.");
    setMessageIsError(false);
  }

  function isRequiredField(field: ResourceField) {
    return (
      field.required ||
      (resource === "services" &&
        values.status === "published" &&
        (field.name === "source_url" || field.name === "verified_at")) ||
      (isBusinessHours &&
        values.is_closed !== "true" &&
        (field.name === "opens_at" || field.name === "closes_at"))
    );
  }

  function renderEditorField(field: ResourceField) {
    if (field.hidden) return null;
    return (
      <div
        className={`resource-form-field${field.kind === "textarea" || field.kind === "address" ? " resource-form-field-wide" : ""}`}
        key={field.name}
      >
        <ResourceInput
          field={field}
          options={options}
          value={values[field.name] ?? ""}
          latitude={values.latitude ?? ""}
          longitude={values.longitude ?? ""}
          disabled={pending}
          required={isRequiredField(field)}
          recordId={editing?.id ? String(editing.id) : null}
          onChange={(value) =>
            setValues((current) => ({ ...current, [field.name]: value }))
          }
          onCoordinatesChange={(latitude, longitude) =>
            setValues((current) => ({
              ...current,
              latitude,
              longitude,
            }))
          }
          onUpload={(file) => uploadImage(field, file)}
        />
      </div>
    );
  }

  return (
    <>
      {isBusinessManager && (
        <div className="resource-switcher" role="group" aria-label="Sezione attività">
          <button
            aria-pressed={!showBusinessHours}
            className="resource-switcher-button"
            onClick={() => changeBusinessView(false)}
            type="button"
          >
            Attività
          </button>
          <button
            aria-pressed={showBusinessHours}
            className="resource-switcher-button"
            onClick={() => changeBusinessView(true)}
            type="button"
          >
            Orari di apertura
          </button>
        </div>
      )}
      <div className={`resource-grid${isWideForm ? " resource-grid-wide" : ""}`}>
        <form
          className={`panel resource-form${isWideForm ? " resource-form-horizontal" : ""}${isEditor ? " resource-form-editor" : ""}`}
          onSubmit={handleSave}
        >
          <div className="resource-form-heading">
            <p className="eyebrow">
              {editing ? "Modifica scheda" : resourceCopy?.eyebrow}
            </p>
            <h2>
              {editing ? "Aggiorna scheda" : resourceCopy?.title}
            </h2>
            {isEditor && (
              <p className="muted">{resourceCopy?.description}</p>
            )}
          </div>
          {activeEditorSections ? (
            <div className="resource-form-sections">
              {activeEditorSections.map((section, index) => (
                <section className="resource-form-section" key={section.title}>
                  <div className="resource-form-section-heading">
                    <span className="resource-form-step">
                      {String(index + 1).padStart(2, "0")}
                    </span>
                    <div>
                      <h3>{section.title}</h3>
                      <p className="muted">{section.description}</p>
                    </div>
                  </div>
                  <div
                    className={`resource-fields-grid resource-fields-${section.columns === 2 ? "two" : "three"}`}
                  >
                    {fields
                      .filter((field) => section.fields.includes(field.name))
                      .map(renderEditorField)}
                  </div>
                  {section.includeCategories && (
                    <fieldset className="field category-fieldset editor-category-fieldset">
                      <legend>Categorie</legend>
                      <div className="category-checkbox-grid">
                        {(options["event-categories"] ?? []).map((category) => (
                          <label className="checkbox-option" key={category.value}>
                            <input
                              checked={eventCategoryIds.includes(category.value)}
                              disabled={pending}
                              onChange={(event) =>
                                setEventCategoryIds((current) =>
                                  event.currentTarget.checked
                                    ? [...current, category.value]
                                    : current.filter((value) => value !== category.value),
                                )
                              }
                              type="checkbox"
                            />
                            <span>{category.label}</span>
                          </label>
                        ))}
                      </div>
                    </fieldset>
                  )}
                </section>
              ))}
            </div>
          ) : (
            fields.map((field) => {
              return (
                <ResourceInput
                  field={field}
                  key={field.name}
                  options={options}
                  value={values[field.name] ?? ""}
                  latitude={values.latitude ?? ""}
                  longitude={values.longitude ?? ""}
                  disabled={pending}
                  required={isRequiredField(field)}
                  recordId={editing?.id ? String(editing.id) : null}
                  onChange={(value) =>
                    setValues((current) => ({ ...current, [field.name]: value }))
                  }
                  onCoordinatesChange={(latitude, longitude) =>
                    setValues((current) => ({
                      ...current,
                      latitude,
                      longitude,
                    }))
                  }
                  onUpload={(file) => uploadImage(field, file)}
                />
              );
            })
          )}
          {message && (
            <p className={`${messageIsError ? "alert alert-error" : "alert"} resource-form-message`}>
              {message}
            </p>
          )}
          <div className={`request-actions${isEditor ? " resource-form-actions" : ""}`}>
            <button className="button button-primary" disabled={pending} type="submit">
              {pending
                ? "Salvataggio…"
                : editing
                  ? "Salva modifiche"
                  : resourceCopy?.createAction}
            </button>
            {editing && (
              <button
                className="button button-secondary"
                disabled={pending}
                onClick={startCreate}
                type="button"
              >
                Annulla
              </button>
            )}
          </div>
        </form>

      <section className="panel resource-list">
        <div className="resource-list-header">
          <div>
            <strong>
              {visibleRecords.length}{" "}
              {visibleRecords.length === 1
                ? resourceCopy?.itemLabel
                : resourceCopy?.itemLabelPlural}
            </strong>
            <div className="muted tiny">
              {isBusinessHours
                ? "Orari collegati alle attività"
                : `${currentRecords.length} voci caricate`}
            </div>
          </div>
          <button className="button button-secondary" onClick={startCreate} type="button">
            {resourceCopy?.addAction}
          </button>
        </div>
        <div className="resource-list-tools">
            {isEventList && (
              <div className="event-filters" aria-label="Filtra gli eventi" role="group">
              {[
                ["all", "Tutti"],
                ["draft", "Bozze"],
                ["published", "Pubblicati"],
                ["past", "Passati"],
              ].map(([value, label]) => (
                <button
                  aria-pressed={eventFilter === value}
                  className="event-filter"
                  key={value}
                  onClick={() => {
                    setCurrentTime(Date.now());
                    setEventFilter(value);
                  }}
                  type="button"
                >
                  {label}
                  <span>{eventFilterCounts[value as keyof typeof eventFilterCounts]}</span>
                </button>
              ))}
              </div>
            )}
            {!isBusinessHours && fields.some((field) => field.name === "status") && (
              <label className="resource-status-filter">
                <span>Stato</span>
                <select
                  onChange={(event) => setStatusFilter(event.currentTarget.value)}
                  value={statusFilter}
                >
                  <option value="all">Tutti</option>
                  <option value="draft">Bozze</option>
                  {managedResource === "businesses" || managedResource === "events" ? (
                    <option value="pending">In revisione</option>
                  ) : null}
                  <option value="published">Pubblicati</option>
                  {managedResource === "businesses" ? <option value="suspended">Sospesi</option> : null}
                  {managedResource === "events" ? <option value="cancelled">Annullati</option> : null}
                  <option value="archived">Archiviati</option>
                </select>
              </label>
            )}
            <label className="resource-search">
              <span className="visually-hidden">
                {isBusinessHours
                  ? "Cerca per attività o giorno"
                  : "Cerca nel catalogo"}
              </span>
              <svg aria-hidden="true" viewBox="0 0 24 24">
                <circle cx="10.8" cy="10.8" r="6.8" />
                <path d="m16 16 4.5 4.5" />
              </svg>
              <input
                onChange={(event) => setSearch(event.currentTarget.value)}
                placeholder={
                  isBusinessHours
                    ? "Cerca attività o giorno"
                    : "Cerca nel catalogo"
                }
                type="search"
                value={search}
              />
            </label>
        </div>
        {currentRecords.length === 0 ? (
          <div className="empty-state">
            {isBusinessHours
              ? "Ancora nessun orario. Aggiungi la prima apertura."
              : `Ancora nessun contenuto. ${resourceCopy?.addAction} per iniziare.`}
          </div>
        ) : visibleRecords.length === 0 ? (
          <div className="empty-state">Nessun risultato per questa ricerca.</div>
        ) : (
          <div className="table-scroll">
            <table>
              <thead>
                <tr>
                  <th>
                    {isBusinessHours
                      ? "Attività"
                      : isEventList
                        ? "Evento"
                        : "Nome"}
                  </th>
                  {isBusinessHours ? (
                    <>
                      <th>Giorno</th>
                      <th>Orario</th>
                    </>
                  ) : (
                    <>
                      <th>Stato</th>
                      {isEventList && <th>Data</th>}
                      {!isEventList && <th>Aggiornato</th>}
                    </>
                  )}
                  <th aria-label="Azioni" />
                </tr>
              </thead>
              <tbody>
                {visibleRecords.map((record) => {
                  const name = String(record.name ?? record.title ?? record.id ?? "");
                  const status = record.status;
                  return (
                    <tr key={String(record.id)}>
                      <td>
                        {isBusinessHours ? (
                          <strong>
                            {businessNames.get(String(record.business_id)) ??
                              "Attività non disponibile"}
                          </strong>
                        ) : isEventList ? (
                          <div className="event-row-title">
                            <div className="event-date">
                              <strong>
                                {new Date(String(record.starts_at)).toLocaleDateString(
                                  "it-IT",
                                  { day: "2-digit" },
                                )}
                              </strong>
                              <span>
                                {new Date(String(record.starts_at))
                                  .toLocaleDateString("it-IT", { month: "short" })
                                  .replace(".", "")}
                              </span>
                            </div>
                            <div>
                              <strong>{name}</strong>
                              <div className="muted tiny">
                                {[record.venue_name, record.address]
                                  .filter(Boolean)
                                  .join(" · ") || "Luogo da definire"}
                              </div>
                            </div>
                          </div>
                        ) : (
                          <>
                            <strong>{name}</strong>
                            <div className="muted tiny">{String(record.slug ?? "")}</div>
                          </>
                        )}
                      </td>
                      {isBusinessHours ? (
                        <>
                          <td>{weekdayLabel(record.weekday)}</td>
                          <td>
                            {record.is_closed ? (
                              <span className="badge badge-archived">Chiuso</span>
                            ) : (
                              <span className="business-hours-value">
                                {String(record.opens_at ?? "").slice(0, 5)} –{" "}
                                {String(record.closes_at ?? "").slice(0, 5)}
                              </span>
                            )}
                          </td>
                        </>
                      ) : (
                        <td>
                          {status ? (
                            <span className={`badge badge-${String(status)}`}>
                              {labelForStatus(status)}
                            </span>
                          ) : (
                            <span className="muted">—</span>
                          )}
                        </td>
                      )}
                      {isEventList ? (
                        <td className="muted tiny">
                          {new Date(String(record.starts_at)).toLocaleTimeString(
                            "it-IT",
                            { hour: "2-digit", minute: "2-digit" },
                          )}
                        </td>
                      ) : !isBusinessHours ? (
                        <td className="muted tiny">
                          {record.updated_at
                            ? new Date(String(record.updated_at)).toLocaleDateString("it-IT")
                            : "—"}
                        </td>
                      ) : null}
                      <td>
                        <div className="table-actions">
                          <button
                            className="text-button"
                            onClick={() => startEdit(record)}
                            type="button"
                          >
                            Modifica
                          </button>
                          <button
                            className="text-button text-button-danger"
                            onClick={() => handleDelete(record)}
                            type="button"
                          >
                            Elimina
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
        {(isBusinessHours ? hasMoreBusinessHours : hasMoreRecords) && (
          <div className="resource-load-more">
            <button
              className="button button-secondary"
              disabled={loadingMoreRecords || pending}
              onClick={() => void loadMoreRecords()}
              type="button"
            >
              {loadingMoreRecords ? "Caricamento…" : isBusinessHours ? "Carica altri orari" : "Carica altri record"}
            </button>
          </div>
        )}
      </section>
      </div>
    </>
  );
}

function weekdayLabel(value: unknown) {
  const weekdayField = getResourceDefinition("business-hours")?.fields.find(
    (field) => field.name === "weekday",
  );
  return (
    weekdayField?.options?.find((option) => option.value === String(value))
      ?.label ?? "Giorno non impostato"
  );
}

type ResourceInputProps = {
  field: ResourceField;
  options: Record<string, ResourceOption[]>;
  value: string;
  latitude: string;
  longitude: string;
  disabled: boolean;
  required: boolean;
  recordId: string | null;
  onChange: (value: string) => void;
  onCoordinatesChange: (latitude: string, longitude: string) => void;
  onUpload: (file: File) => void;
};

function ResourceInput({
  field,
  options,
  value,
  latitude,
  longitude,
  disabled,
  required,
  recordId,
  onChange,
  onCoordinatesChange,
  onUpload,
}: ResourceInputProps) {
  if (field.hidden) return null;

  if (field.kind === "address") {
    return (
      <AddressSearchInput
        disabled={disabled}
        latitude={latitude}
        longitude={longitude}
        onChange={onChange}
        onCoordinatesChange={onCoordinatesChange}
        value={value}
      />
    );
  }

  if (field.kind === "checkbox") {
    return (
      <label className="field field-checkbox">
        <span>{field.label}</span>
        <input
          checked={value === "true"}
          disabled={disabled}
          onChange={(event) => onChange(String(event.currentTarget.checked))}
          type="checkbox"
        />
        <span className="checkbox-switch" aria-hidden="true" />
      </label>
    );
  }

  if (field.kind === "image") {
    return (
      <label className="field">
        {field.label}
        <input
          accept="image/jpeg,image/png,image/webp"
          disabled={disabled || !recordId}
          onChange={(event) => {
            const file = event.currentTarget.files?.[0];
            if (file) onUpload(file);
          }}
          type="file"
        />
        {value && <span className="muted tiny">Percorso: {value}</span>}
        {!recordId && (
          <span className="muted tiny">Salva prima la scheda per caricare il file.</span>
        )}
      </label>
    );
  }

  const fieldLabel = (
    <span>
      {field.label}
      {required && (
        <span aria-hidden="true" className="required-marker">
          {" "}*
        </span>
      )}
    </span>
  );

  if (field.kind === "select") {
    const choices =
      field.options ??
      options[field.source ?? ""] ??
      [];
    return (
      <label className="field">
        {fieldLabel}
        <select
          disabled={disabled}
          onChange={(event) => onChange(event.currentTarget.value)}
          required={required}
          value={value}
        >
          {!required && <option value="">Nessuno</option>}
          {choices.map((option) => (
            <option key={option.value} value={option.value}>
              {option.label}
            </option>
          ))}
        </select>
      </label>
    );
  }

  if (field.kind === "textarea") {
    return (
      <label className="field">
        {fieldLabel}
        <textarea
          disabled={disabled}
          onChange={(event) => onChange(event.currentTarget.value)}
          required={required}
          value={value}
        />
      </label>
    );
  }

  return (
    <label className="field">
      {fieldLabel}
      <input
        disabled={disabled}
        onChange={(event) => onChange(event.currentTarget.value)}
        required={required}
        step={field.kind === "number" ? "any" : undefined}
        type={field.kind}
        value={value}
      />
    </label>
  );
}
