import { getAdminSession } from "@/lib/admin";
import { connection } from "next/server";

type GeoapifyPlace = {
  formatted?: unknown;
  address_line1?: unknown;
  address_line2?: unknown;
  lat?: unknown;
  lon?: unknown;
};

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

  const apiKey = process.env.GEOAPIFY_API_KEY;
  if (!apiKey) {
    return Response.json(
      { error: "Configura GEOAPIFY_API_KEY per cercare gli indirizzi." },
      { status: 503 },
    );
  }

  const params = new URL(request.url).searchParams;
  const input = params.get("input")?.trim();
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
    const url = new URL("https://api.geoapify.com/v1/geocode/autocomplete");
    url.searchParams.set("text", input);
    url.searchParams.set("filter", "countrycode:it");
    url.searchParams.set("lang", "it");
    url.searchParams.set("limit", "5");
    url.searchParams.set("format", "json");
    url.searchParams.set("apiKey", apiKey);

    const response = await fetch(url, { cache: "no-store" });
    if (!response.ok) {
      console.error("Geoapify autocomplete failed", response.status);
      return Response.json(
        {
          error:
            response.status === 429
              ? "Limite di richieste Geoapify raggiunto. Riprova più tardi."
              : response.status === 401 || response.status === 403
                ? "Geoapify non autorizza questa chiave API."
                : "Geoapify non è raggiungibile. Riprova.",
        },
        { status: response.status === 429 ? 429 : 502 },
      );
    }

    const result = (await response.json()) as {
      results?: GeoapifyPlace[];
    };
    const suggestions: {
      id: string;
      description: string;
      mainText: string;
      secondaryText: string;
      latitude: number;
      longitude: number;
    }[] = [];

    for (const place of result.results ?? []) {
      const description =
        typeof place.formatted === "string" ? place.formatted : "";
      const latitude = place.lat;
      const longitude = place.lon;
      if (
        !description ||
        typeof latitude !== "number" ||
        !Number.isFinite(latitude) ||
        typeof longitude !== "number" ||
        !Number.isFinite(longitude)
      ) {
        continue;
      }

      suggestions.push({
        id: String(suggestions.length),
        description,
        mainText:
          typeof place.address_line1 === "string" && place.address_line1
            ? place.address_line1
            : description,
        secondaryText:
          typeof place.address_line2 === "string" ? place.address_line2 : "",
        latitude,
        longitude,
      });
    }

    return Response.json({
      suggestions: suggestions.slice(0, 5),
    });
  } catch (error) {
    console.error("CutroGo Geoapify autocomplete request failed", error);
    return Response.json(
      { error: "Errore di rete durante la ricerca indirizzi." },
      { status: 502 },
    );
  }
}
