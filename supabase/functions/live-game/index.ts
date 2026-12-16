// Reads the champions of a player's running game from the Riot API.
//
// The Riot API key lives only here, as the secret RIOT_API_KEY: Riot's
// policies forbid putting it in an app. Only signed-in users can call this
// function (Supabase checks their token). The answer contains champion IDs
// only, never other players' names or IDs.

// Helpers (kept in this file so it can be pasted into the Supabase dashboard).

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/// An error the app shows to the user as it is.
function fail(message: string, status: number): Response {
  return json({ message }, status);
}

// Platform (server) -> regional route for account-v1.
const regions: Record<string, string> = {
  eun1: "europe", euw1: "europe", tr1: "europe", ru: "europe",
  na1: "americas", br1: "americas", la1: "americas", la2: "americas",
  kr: "asia", jp1: "asia", oc1: "sea",
};

const riotKey = Deno.env.get("RIOT_API_KEY") ?? "";

async function riot(url: string): Promise<Response> {
  return await fetch(url, {
    headers: { "X-Riot-Token": riotKey },
    signal: AbortSignal.timeout(10_000),
  });
}

function riotFailure(status: number): Response {
  if (status === 401 || status === 403) {
    return fail("The server's Riot API key is missing or expired.", 502);
  }
  if (status === 429) {
    return fail("Too many lookups right now. Try again in a minute.", 503);
  }
  return fail(`Riot's server answered ${status}. Try again later.`, 502);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return fail("Use POST.", 405);
  if (!riotKey) return fail("The server has no Riot API key yet.", 500);

  let body: { gameName?: unknown; tagLine?: unknown; platform?: unknown };
  try {
    body = await req.json();
  } catch {
    return fail("Send a JSON body.", 400);
  }
  const gameName = typeof body.gameName === "string" ? body.gameName.trim() : "";
  const tagLine = typeof body.tagLine === "string" ? body.tagLine.trim() : "";
  const platform = typeof body.platform === "string" ? body.platform : "";
  const region = regions[platform];
  if (!gameName || gameName.length > 16 || !tagLine || tagLine.length > 5 || !region) {
    return fail("Enter your Riot ID as Name#TAG and choose your server.", 400);
  }

  try {
    const account = await riot(
      `https://${region}.api.riotgames.com/riot/account/v1/accounts/by-riot-id/` +
        `${encodeURIComponent(gameName)}/${encodeURIComponent(tagLine)}`,
    );
    if (account.status === 404) return fail("No player with this Riot ID.", 404);
    if (!account.ok) return riotFailure(account.status);
    const { puuid } = await account.json();

    const game = await riot(
      `https://${platform}.api.riotgames.com/lol/spectator/v5/active-games/by-summoner/${puuid}`,
    );
    if (game.status === 404) {
      return fail(
        "This player is not in a game right now. Try again once the game has loaded.",
        404,
      );
    }
    if (!game.ok) return riotFailure(game.status);
    const { participants } = await game.json() as {
      participants: { puuid: string; teamId: number; championId: number }[];
    };

    const me = participants.find((p) => p.puuid === puuid);
    if (!me) return fail("Could not find you in this game.", 404);
    return json({
      champion: me.championId,
      allies: participants
        .filter((p) => p.teamId === me.teamId && p.puuid !== puuid)
        .map((p) => p.championId),
      enemies: participants
        .filter((p) => p.teamId !== me.teamId)
        .map((p) => p.championId),
    });
  } catch (_) {
    return fail("Could not reach Riot's server. Try again later.", 504);
  }
});
