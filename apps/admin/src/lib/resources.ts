export type ResourceName =
  | "businesses"
  | "business-categories"
  | "events"
  | "event-categories"
  | "places"
  | "services"
  | "business-hours";

export type ResourceOption = {
  label: string;
  value: string;
};

export type ResourceField = {
  name: string;
  label: string;
  kind:
    | "text"
    | "textarea"
    | "number"
    | "select"
    | "datetime-local"
    | "time"
    | "checkbox"
    | "image"
    | "address";
  required?: boolean;
  hidden?: boolean;
  options?: readonly ResourceOption[];
  source?: string;
};

type ResourceDefinition = {
  title: string;
  table: string;
  orderField: string;
  hasUpdatedAt?: boolean;
  fields: readonly ResourceField[];
};

const businessStatuses = [
  { value: "draft", label: "Bozza" },
  { value: "pending", label: "In revisione" },
  { value: "published", label: "Pubblicata" },
  { value: "suspended", label: "Sospesa" },
  { value: "archived", label: "Archiviata" },
] as const;

const eventStatuses = [
  { value: "draft", label: "Bozza" },
  { value: "pending", label: "In revisione" },
  { value: "published", label: "Pubblicato" },
  { value: "cancelled", label: "Annullato" },
  { value: "archived", label: "Archiviato" },
] as const;

const contentStatuses = [
  { value: "draft", label: "Bozza" },
  { value: "published", label: "Pubblicato" },
  { value: "archived", label: "Archiviato" },
] as const;

export const resourceDefinitions: Record<ResourceName, ResourceDefinition> = {
  businesses: {
    title: "Attività",
    table: "businesses",
    orderField: "name",
    hasUpdatedAt: true,
    fields: [
      { name: "name", label: "Nome", kind: "text", required: true },
      { name: "slug", label: "Slug", kind: "text", hidden: true },
      {
        name: "municipality_id",
        label: "Comune",
        kind: "select",
        source: "municipalities",
        required: true,
      },
      {
        name: "category_id",
        label: "Categoria",
        kind: "select",
        source: "business-categories",
      },
      { name: "short_description", label: "Descrizione breve", kind: "textarea" },
      { name: "description", label: "Descrizione", kind: "textarea" },
      { name: "address", label: "Indirizzo", kind: "address" },
      { name: "phone", label: "Telefono", kind: "text" },
      { name: "email", label: "Email", kind: "text" },
      { name: "website_url", label: "Sito web", kind: "text" },
      { name: "whatsapp_number", label: "WhatsApp", kind: "text" },
      { name: "latitude", label: "Latitudine", kind: "number", hidden: true },
      { name: "longitude", label: "Longitudine", kind: "number", hidden: true },
      { name: "logo_path", label: "Logo", kind: "image" },
      {
        name: "status",
        label: "Stato",
        kind: "select",
        options: businessStatuses,
        required: true,
      },
    ],
  },
  "business-categories": {
    title: "Categorie attività",
    table: "business_categories",
    orderField: "sort_order",
    fields: [
      { name: "name", label: "Nome", kind: "text", required: true },
      { name: "slug", label: "Slug", kind: "text", hidden: true },
      { name: "description", label: "Descrizione", kind: "textarea" },
      { name: "sort_order", label: "Ordine", kind: "number", required: true },
      { name: "is_active", label: "Attiva", kind: "checkbox" },
    ],
  },
  events: {
    title: "Eventi",
    table: "events",
    orderField: "starts_at",
    hasUpdatedAt: true,
    fields: [
      { name: "title", label: "Titolo", kind: "text", required: true },
      { name: "slug", label: "Slug", kind: "text", hidden: true },
      {
        name: "municipality_id",
        label: "Comune",
        kind: "select",
        source: "municipalities",
        required: true,
      },
      { name: "summary", label: "Sintesi", kind: "textarea" },
      { name: "description", label: "Descrizione", kind: "textarea" },
      { name: "starts_at", label: "Inizio", kind: "datetime-local", required: true },
      { name: "ends_at", label: "Fine", kind: "datetime-local" },
      { name: "venue_name", label: "Luogo", kind: "text" },
      { name: "address", label: "Indirizzo", kind: "address" },
      { name: "latitude", label: "Latitudine", kind: "number", hidden: true },
      { name: "longitude", label: "Longitudine", kind: "number", hidden: true },
      { name: "organizer_name", label: "Organizzatore", kind: "text" },
      { name: "contact_url", label: "Link contatto", kind: "text" },
      { name: "price_label", label: "Prezzo", kind: "text" },
      { name: "cover_path", label: "Locandina", kind: "image" },
      {
        name: "status",
        label: "Stato",
        kind: "select",
        options: eventStatuses,
        required: true,
      },
    ],
  },
  "event-categories": {
    title: "Categorie eventi",
    table: "event_categories",
    orderField: "sort_order",
    fields: [
      { name: "name", label: "Nome", kind: "text", required: true },
      { name: "slug", label: "Slug", kind: "text", hidden: true },
      { name: "sort_order", label: "Ordine", kind: "number", required: true },
      { name: "is_active", label: "Attiva", kind: "checkbox" },
    ],
  },
  places: {
    title: "Luoghi",
    table: "places",
    orderField: "name",
    hasUpdatedAt: true,
    fields: [
      { name: "name", label: "Nome", kind: "text", required: true },
      { name: "slug", label: "Slug", kind: "text", hidden: true },
      {
        name: "municipality_id",
        label: "Comune",
        kind: "select",
        source: "municipalities",
        required: true,
      },
      { name: "description", label: "Descrizione", kind: "textarea" },
      { name: "address", label: "Indirizzo", kind: "address" },
      { name: "latitude", label: "Latitudine", kind: "number", hidden: true },
      { name: "longitude", label: "Longitudine", kind: "number", hidden: true },
      { name: "website_url", label: "Sito web", kind: "text" },
      { name: "cover_path", label: "Immagine", kind: "image" },
      {
        name: "status",
        label: "Stato",
        kind: "select",
        options: contentStatuses,
        required: true,
      },
    ],
  },
  services: {
    title: "Servizi utili",
    table: "useful_services",
    orderField: "title",
    hasUpdatedAt: true,
    fields: [
      { name: "title", label: "Titolo", kind: "text", required: true },
      {
        name: "municipality_id",
        label: "Comune",
        kind: "select",
        source: "municipalities",
        required: true,
      },
      { name: "category", label: "Categoria", kind: "text", required: true },
      { name: "description", label: "Descrizione", kind: "textarea" },
      { name: "phone", label: "Telefono", kind: "text" },
      { name: "website_url", label: "Sito web", kind: "text" },
      { name: "address", label: "Indirizzo", kind: "address" },
      { name: "image_path", label: "Immagine", kind: "image" },
      { name: "source_url", label: "Fonte", kind: "text" },
      { name: "verified_at", label: "Verificato il", kind: "datetime-local" },
      {
        name: "status",
        label: "Stato",
        kind: "select",
        options: contentStatuses,
        required: true,
      },
    ],
  },
  "business-hours": {
    title: "Orari attività",
    table: "business_hours",
    orderField: "weekday",
    fields: [
      {
        name: "business_id",
        label: "Attività",
        kind: "select",
        source: "businesses",
        required: true,
      },
      {
        name: "weekday",
        label: "Giorno",
        kind: "select",
        options: [
          { value: "0", label: "Domenica" },
          { value: "1", label: "Lunedì" },
          { value: "2", label: "Martedì" },
          { value: "3", label: "Mercoledì" },
          { value: "4", label: "Giovedì" },
          { value: "5", label: "Venerdì" },
          { value: "6", label: "Sabato" },
        ],
        required: true,
      },
      { name: "opens_at", label: "Apre", kind: "time" },
      { name: "closes_at", label: "Chiude", kind: "time" },
      { name: "is_closed", label: "Chiuso", kind: "checkbox" },
    ],
  },
};

export function isResourceName(value: string): value is ResourceName {
  return Object.hasOwn(resourceDefinitions, value);
}

export function getResourceDefinition(value: string) {
  return isResourceName(value) ? resourceDefinitions[value] : null;
}

export function labelForStatus(value: unknown) {
  const status = String(value ?? "");
  const choices = [
    ...businessStatuses,
    ...eventStatuses,
    ...contentStatuses,
    { value: "active", label: "Attivo" },
    { value: "pending", label: "In revisione" },
    { value: "revoked", label: "Revocato" },
  ];
  return choices.find((choice) => choice.value === status)?.label ?? status;
}
