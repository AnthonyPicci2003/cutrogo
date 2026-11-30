import { getAdminSession } from "@/lib/admin";
import { connection } from "next/server";

type GooglePlace = {
  place_id: string;
  description: string;
  structured_formatting?: {
    main_text?: string;
    secondary_text?: string;
  };
};

function googlePlacesUrl(
  path: string,
  parameters: Record<string, string>,
  apiKey: string,
) {
  const url = new URL(`https://maps.googleapis.com/maps/api/place/${path}/json`);
  for (const [name, value] of Object.entries(parameters)) {
    url.searchParams.set(name, value);
  }
  url.searchParams.set("key", apiKey);
  return url;
}

async function authorize() {
  try {
    const session = await getAdminSession();
    return session ? null : Response.json({ error: "Accesso negato." }, { status: 401 });
  } catch (error) {
    console.error("CutroGo address search authorization failed", error);
    return Response.json(
      { error: "Verifica dell’accesso non riuscita." },
      { status: 503 },
    );
  }
}

export async function GET(request: Request) {
  await connection();
  const authorizationError = await authorize();
  if (authorizationError) return authorizationError;

  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    return Response.json(
      { error: "Configura GOOGLE_MAPS_API_KEY per cercare gli indirizzi." },
      { status: 503 },
    );
  }

  const params = new URL(request.url).searchParams;
  const input = params.get("input")?.trim();
  const placeId = params.get("placeId")?.trim();
  if (input && placeId) {
    return Response.json(
      { error: "Richiesta di ricerca non valida." },
      { status: 400 },
    );
  }

  if (placeId) {
    if (placeId.length > 200) {
      return Response.json({ error: "Identificativo non valido." }, { status: 400 });
    }
    return getPlaceDetails(placeId, apiKey);
  }
  if (!input || input.length < 3 || input.length > 200) {
    return Response.json(
      { error: "Inserisci almeno tre caratteri per cercare." },
      { status: 400 },
    );
  }
  return getSuggestions(input, apiKey);
}

async function getSuggestions(input: string, apiKey: string) {
  try {
    const response = await fetch(
      googlePlacesUrl("autocomplete", {
        input,
        components: "country:it",
        language: "it",
      }, apiKey),
      { cache: "no-store" },
    );
    if (!response.ok) {
      return Response.json(
        { error: "Google Places non è raggiungibile. Riprova." },
        { status: 502 },
      );
    }
    const result = (await response.json()) as {
      status?: string;
      error_message?: string;
      predictions?: GooglePlace[];
    };
    if (result.status !== "OK" && result.status !== "ZERO_RESULTS") {
      console.error("Google Places autocomplete failed", result.status);
      return Response.json(
        {
          error:
            result.status === "OVER_QUERY_LIMIT"
              ? "Quota Google Places esaurita. Riprova più tardi."
              : result.status === "REQUEST_DENIED"
                ? "Google Places non autorizza questa chiave API."
                : "Ricerca indirizzi non riuscita.",
        },
        { status: result.status === "OVER_QUERY_LIMIT" ? 429 : 502 },
      );
    }
    return Response.json({
      suggestions: (result.predictions ?? []).slice(0, 5).map((place) => ({
        placeId: place.place_id,
        description: place.description,
        mainText:
          place.structured_formatting?.main_text ?? place.description,
        secondaryText: place.structured_formatting?.secondary_text ?? "",
      })),
    });
  } catch (error) {
    console.error("CutroGo Google Places autocomplete request failed", error);
    return Response.json(
      { error: "Errore di rete durante la ricerca indirizzi." },
      { status: 502 },
    );
  }
}

async function getPlaceDetails(placeId: string, apiKey: string) {
  try {
    const response = await fetch(
      googlePlacesUrl("details", {
        place_id: placeId,
        fields: "formatted_address,geometry/location",
        language: "it",
      }, apiKey),
      { cache: "no-store" },
    );
    if (!response.ok) {
      return Response.json(
        { error: "Dettagli indirizzo non disponibili. Riprova." },
        { status: 502 },
      );
    }
    const result = (await response.json()) as {
      status?: string;
      result?: {
        formatted_address?: string;
        geometry?: { location?: { lat?: number; lng?: number } };
      };
    };
    const address = result.result?.formatted_address;
    const latitude = result.result?.geometry?.location?.lat;
    const longitude = result.result?.geometry?.location?.lng;
    if (
      result.status !== "OK" ||
      !address ||
      typeof latitude !== "number" ||
      typeof longitude !== "number"
    ) {
      return Response.json(
        { error: "Google Places non ha restituito le coordinate." },
        { status: 502 },
      );
    }
    return Response.json({ place: { address, latitude, longitude } });
  } catch (error) {
    console.error("CutroGo Google Places details request failed", error);
    return Response.json(
      { error: "Errore di rete durante il caricamento dell’indirizzo." },
      { status: 502 },
    );
  }
}
