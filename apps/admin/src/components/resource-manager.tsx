"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState, useTransition } from "react";

import { deleteResource, saveResource } from "@/app/actions/resources";
import {
  getResourceDefinition,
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
};

const uploadBuckets: Partial<Record<ResourceName, string>> = {
  businesses: "business-media",
  events: "event-media",
  places: "place-media",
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
}: ResourceManagerProps) {
  const definition = getResourceDefinition(resource);
  const router = useRouter();
  const [pending, startTransition] = useTransition();
  const [editing, setEditing] = useState<ResourceRecord | null>(null);
  const [values, setValues] = useState<Record<string, string>>({});
  const [eventCategoryIds, setEventCategoryIds] = useState<string[]>([]);
  const [message, setMessage] = useState("");
  const [search, setSearch] = useState("");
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
  const isEventList = resource === "events";
  const now = currentTime;
  const matchingRecords = records.filter((record) => {
    const status = String(record.status ?? "");
    const startsAt = new Date(String(record.starts_at ?? "")).getTime();
    const isPast = Number.isFinite(startsAt) && startsAt < now;
    const matchesFilter =
      eventFilter === "all" ||
      (eventFilter === "draft" && status === "draft") ||
      (eventFilter === "published" && status === "published") ||
      (eventFilter === "past" && isPast);
    const query = search.trim().toLocaleLowerCase("it-IT");
    const searchableText = isEventList
      ? [record.title, record.venue_name, record.address, record.summary]
          .map((value) => String(value ?? ""))
          .join(" ")
      : Object.values(record)
          .map((value) => String(value ?? ""))
          .join(" ");

    return (
      matchesFilter &&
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
    : matchingRecords;
  const eventFilterCounts = {
    all: records.length,
    draft: records.filter((record) => record.status === "draft").length,
    published: records.filter((record) => record.status === "published").length,
    past: records.filter((record) => {
      const startsAt = new Date(String(record.starts_at ?? "")).getTime();
      return Number.isFinite(startsAt) && startsAt < now;
    }).length,
  };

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
            : field.options?.[0]?.value ??
              options[field.source ?? ""]?.[0]?.value ??
              "",
        ]),
      ),
    );
    setMessage("");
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
    setEventCategoryIds(
      eventCategoriesByEvent[String(record.id)] ?? [],
    );
  }

  function handleSave(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    startTransition(() => {
      void saveResource(
        resource,
        editing?.id ? String(editing.id) : null,
        values,
        eventCategoryIds,
      ).then((result) => {
        if (result.error) {
          setMessage(result.error);
          return;
        }
        setMessage("Modifiche salvate.");
        setEditing(null);
        setValues({});
        setEventCategoryIds([]);
        router.refresh();
      });
    });
  }

  function handleDelete(record: ResourceRecord) {
    if (!record.id || !window.confirm("Eliminare definitivamente questo record?")) {
      return;
    }
    startTransition(() => {
      void deleteResource(resource, String(record.id)).then((result) => {
        setMessage(result.error ?? "Record eliminato.");
        router.refresh();
      });
    });
  }

  async function uploadImage(field: ResourceField, file: File) {
    const recordId = editing?.id;
    const bucket = uploadBuckets[resource as ResourceName];
    const client = createSupabaseBrowserClient();
    if (!recordId || !bucket || !client) {
      setMessage("Salva prima il record e configura la sessione Supabase.");
      return;
    }
    if (!file.type.startsWith("image/") || file.size > 10 * 1024 * 1024) {
      setMessage("Carica un’immagine valida di massimo 10 MB.");
      return;
    }

    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, "-");
    const path = `${recordId}/${createUploadId()}-${safeName}`;
    const { error } = await client.storage.from(bucket).upload(path, file);
    if (error) {
      setMessage("Upload non riuscito. Verifica le policy Storage e riprova.");
      console.error("CutroGo admin media upload failed", error);
      return;
    }
    setValues((current) => ({ ...current, [field.name]: path }));
    setMessage("Immagine caricata. Salva il modulo per associare il percorso.");
  }

  return (
    <div className="resource-grid">
      <form className="panel resource-form" onSubmit={handleSave}>
        <div>
          <p className="eyebrow">{editing ? "Modifica" : "Nuovo record"}</p>
          <h2>{editing ? "Aggiorna scheda" : "Crea scheda"}</h2>
        </div>
        {fields.map((field) => (
          <ResourceInput
            field={field}
            key={field.name}
            options={options}
            value={values[field.name] ?? ""}
            disabled={pending}
            recordId={editing?.id ? String(editing.id) : null}
            onChange={(value) =>
              setValues((current) => ({ ...current, [field.name]: value }))
            }
            onUpload={(file) => uploadImage(field, file)}
          />
        ))}
        {resource === "events" && (
          <fieldset className="field">
            <legend>Categorie</legend>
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
                {category.label}
              </label>
            ))}
          </fieldset>
        )}
        {message && (
          <p className={message.includes("non riusc") ? "alert alert-error" : "alert"}>
            {message}
          </p>
        )}
        <div className="request-actions">
          <button className="button button-primary" disabled={pending} type="submit">
            {pending ? "Salvataggio…" : "Salva"}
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
              {isEventList
                ? `${visibleRecords.length} ${visibleRecords.length === 1 ? "evento" : "eventi"}`
                : `${visibleRecords.length} record`}
            </strong>
            <div className="muted tiny">Massimo 100 voci mostrate</div>
          </div>
          <button className="button button-secondary" onClick={startCreate} type="button">
            Nuovo {isEventList ? "evento" : "record"}
          </button>
        </div>
        {isEventList && (
          <div className="event-list-tools">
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
            <label className="event-search">
              <span className="visually-hidden">Cerca per titolo o luogo</span>
              <svg aria-hidden="true" viewBox="0 0 24 24">
                <circle cx="10.8" cy="10.8" r="6.8" />
                <path d="m16 16 4.5 4.5" />
              </svg>
              <input
                onChange={(event) => setSearch(event.currentTarget.value)}
                placeholder="Cerca per titolo o luogo"
                type="search"
                value={search}
              />
            </label>
          </div>
        )}
        {records.length === 0 ? (
          <div className="empty-state">
            {isEventList
              ? "Ancora nessun evento. Crea il primo appuntamento."
              : "Ancora nessun contenuto. Crea la prima scheda."}
          </div>
        ) : visibleRecords.length === 0 ? (
          <div className="empty-state">Nessun risultato per questa ricerca.</div>
        ) : (
          <div className="table-scroll">
            <table>
              <thead>
                <tr>
                  <th>{isEventList ? "Evento" : "Nome"}</th>
                  <th>Stato</th>
                  {isEventList && <th>Data</th>}
                  {!isEventList && <th>Aggiornato</th>}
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
                        {isEventList ? (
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
                      <td>
                        {status ? (
                          <span className={`badge badge-${String(status)}`}>
                            {labelForStatus(status)}
                          </span>
                        ) : (
                          <span className="muted">—</span>
                        )}
                      </td>
                      {isEventList ? (
                        <td className="muted tiny">
                          {new Date(String(record.starts_at)).toLocaleTimeString(
                            "it-IT",
                            { hour: "2-digit", minute: "2-digit" },
                          )}
                        </td>
                      ) : (
                        <td className="muted tiny">
                          {record.updated_at
                            ? new Date(String(record.updated_at)).toLocaleDateString("it-IT")
                            : "—"}
                        </td>
                      )}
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
      </section>
    </div>
  );
}

type ResourceInputProps = {
  field: ResourceField;
  options: Record<string, ResourceOption[]>;
  value: string;
  disabled: boolean;
  recordId: string | null;
  onChange: (value: string) => void;
  onUpload: (file: File) => void;
};

function ResourceInput({
  field,
  options,
  value,
  disabled,
  recordId,
  onChange,
  onUpload,
}: ResourceInputProps) {
  if (field.kind === "checkbox") {
    return (
      <label className="field">
        <span>{field.label}</span>
        <input
          checked={value === "true"}
          disabled={disabled}
          onChange={(event) => onChange(String(event.currentTarget.checked))}
          type="checkbox"
        />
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

  if (field.kind === "select") {
    const choices =
      field.options ??
      options[field.source ?? ""] ??
      [];
    return (
      <label className="field">
        {field.label}
        <select
          disabled={disabled}
          onChange={(event) => onChange(event.currentTarget.value)}
          required={field.required}
          value={value}
        >
          {!field.required && <option value="">Nessuno</option>}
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
        {field.label}
        <textarea
          disabled={disabled}
          onChange={(event) => onChange(event.currentTarget.value)}
          required={field.required}
          value={value}
        />
      </label>
    );
  }

  return (
    <label className="field">
      {field.label}
      <input
        disabled={disabled}
        onChange={(event) => onChange(event.currentTarget.value)}
        required={field.required}
        step={field.kind === "number" ? "any" : undefined}
        type={field.kind}
        value={value}
      />
    </label>
  );
}
