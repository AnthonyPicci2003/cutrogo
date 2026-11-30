"use client";

import { useEffect, useState } from "react";

type PlaceSuggestion = {
  placeId: string;
  description: string;
  mainText: string;
  secondaryText: string;
};

type AddressSearchInputProps = {
  value: string;
  latitude: string;
  longitude: string;
  disabled: boolean;
  onChange: (address: string) => void;
  onCoordinatesChange: (latitude: string, longitude: string) => void;
};

export function AddressSearchInput({
  value,
  latitude,
  longitude,
  disabled,
  onChange,
  onCoordinatesChange,
}: AddressSearchInputProps) {
  const [suggestions, setSuggestions] = useState<PlaceSuggestion[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");
  const hasSelection = latitude !== "" && longitude !== "";

  useEffect(() => {
    const query = value.trim();
    if (hasSelection || query.length < 3) return;

    let active = true;
    const timer = window.setTimeout(async () => {
      setLoading(true);
      setError("");
      try {
        const response = await fetch(
          `/api/places?input=${encodeURIComponent(query)}`,
        );
        const result = (await response.json()) as {
          suggestions?: PlaceSuggestion[];
          error?: string;
        };
        if (!response.ok) {
          throw new Error(result.error ?? "Ricerca indirizzi non riuscita.");
        }
        if (active) setSuggestions(result.suggestions ?? []);
      } catch (requestError) {
        if (active) {
          setSuggestions([]);
          setError(
            requestError instanceof Error
              ? requestError.message
              : "Ricerca indirizzi non riuscita.",
          );
        }
      } finally {
        if (active) setLoading(false);
      }
    }, 300);

    return () => {
      active = false;
      window.clearTimeout(timer);
    };
  }, [hasSelection, value]);

  async function selectSuggestion(suggestion: PlaceSuggestion) {
    setLoading(true);
    setError("");
    try {
      const response = await fetch(
        `/api/places?placeId=${encodeURIComponent(suggestion.placeId)}`,
      );
      const result = (await response.json()) as {
        place?: { address: string; latitude: number; longitude: number };
        error?: string;
      };
      if (!response.ok || !result.place) {
        throw new Error(result.error ?? "Dettaglio indirizzo non disponibile.");
      }
      onChange(result.place.address);
      onCoordinatesChange(
        String(result.place.latitude),
        String(result.place.longitude),
      );
      setSuggestions([]);
    } catch (requestError) {
      setError(
        requestError instanceof Error
          ? requestError.message
          : "Indirizzo non selezionato.",
      );
    } finally {
      setLoading(false);
    }
  }

  function clearSelection() {
    onChange("");
    onCoordinatesChange("", "");
    setSuggestions([]);
    setError("");
  }

  function openDirections() {
    const url = new URL("https://www.google.com/maps/search/");
    url.searchParams.set("api", "1");
    url.searchParams.set("query", value);
    window.open(url.toString(), "_blank", "noopener,noreferrer");
  }

  return (
    <div className="field address-search-field">
      <label htmlFor="address-search">Indirizzo</label>
      <div className="address-search-control">
        <input
          autoComplete="off"
          disabled={disabled}
          id="address-search"
          onChange={(event) => {
            onChange(event.currentTarget.value);
            onCoordinatesChange("", "");
            setSuggestions([]);
            setError("");
          }}
          placeholder="Cerca indirizzo..."
          readOnly={hasSelection}
          type="search"
          value={value}
        />
        {hasSelection ? (
          <button
            aria-label="Cambia indirizzo"
            className="address-clear"
            disabled={disabled}
            onClick={clearSelection}
            type="button"
          >
            ×
          </button>
        ) : loading ? (
          <span aria-label="Ricerca in corso" className="address-spinner" />
        ) : null}
      </div>
      {!hasSelection && suggestions.length > 0 && (
        <ul className="address-suggestions" role="listbox">
          {suggestions.map((suggestion) => (
            <li key={suggestion.placeId}>
              <button
                onClick={() => void selectSuggestion(suggestion)}
                aria-selected={false}
                role="option"
                type="button"
              >
                <span aria-hidden="true">📍</span>
                <span>
                  <strong>{suggestion.mainText}</strong>
                  {suggestion.secondaryText && (
                    <small>{suggestion.secondaryText}</small>
                  )}
                </span>
              </button>
            </li>
          ))}
        </ul>
      )}
      {error && <span className="address-search-error">{error}</span>}
      {hasSelection && (
        <button
          className="button button-secondary address-directions"
          onClick={openDirections}
          type="button"
        >
          <span aria-hidden="true">🗺️</span>
          Indicazioni stradali
        </button>
      )}
    </div>
  );
}
