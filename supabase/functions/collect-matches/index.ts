// Collects ranked solo games and adds their item results to the win-rate
// tables. Run by pg_cron every 3 minutes (supabase/cron.sql).
//
// One run uses at most BUDGET Riot requests, so a development key (100
// requests per 2 minutes) is never exceeded. Players come from the
// Challenger ladder of one server, and from the players in collected games.
//
// Only callers with the secret COLLECTOR_TOKEN may run it. Deploy it with
// "Verify JWT" turned OFF, because pg_cron has no user token.

import { createClient } from "jsr:@supabase/supabase-js@2";

// Secrets are read on every run, so a renewed Riot key works at once.
let riotKey = "";
const platform = Deno.env.get("COLLECT_PLATFORM") ?? "euw1";
const regions: Record<string, string> = {
  eun1: "europe", euw1: "europe", tr1: "europe", ru: "europe",
  na1: "americas", br1: "americas", la1: "americas", la2: "americas",
  kr: "asia", jp1: "asia", oc1: "sea",
};
const region = regions[platform] ?? "europe";

const BUDGET = 80;            // Riot requests per run
const PLAYERS_PER_RUN = 3;    // match lists fetched when the queue runs low
const QUEUE_LOW = 40;
const RANKED_SOLO = 420;
const MIN_GAME_SECONDS = 600; // shorter games are remakes or early surrenders

class OutOfBudget extends Error {}

let used = 0;
async function riot(url: string): Promise<Response> {
  if (used >= BUDGET) throw new OutOfBudget();
  used++;
  const response = await fetch(url, {
    headers: { "X-Riot-Token": riotKey },
    signal: AbortSignal.timeout(10_000),
  });
  if (response.status === 429) throw new OutOfBudget();
  return response;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

type Counts = { games: number; wins: number };
function add(map: Map<string, Counts>, key: string, won: boolean) {
  const c = map.get(key) ?? { games: 0, wins: 0 };
  c.games++;
  if (won) c.wins++;
  map.set(key, c);
}

Deno.serve(async (req) => {
  used = 0;
  riotKey = (Deno.env.get("RIOT_API_KEY") ?? "").trim();
  const collectorToken = Deno.env.get("COLLECTOR_TOKEN") ?? "";
  if (!collectorToken || req.headers.get("x-collector-token") !== collectorToken) {
    return json({ message: "Forbidden" }, 403);
  }
  if (!riotKey) return json({ message: "No RIOT_API_KEY secret." }, 500);

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const report = {
    requests: 0, queued: 0, matches: 0, skipped: 0,
    stoppedEarly: false, problem: "",
    ladder: "", players: 0,
  };
  const items = new Map<string, Counts>();
  const matchups = new Map<string, Counts>();
  const done: string[] = [];
  const newPlayers = new Set<string>();

  try {
    // 1. Keep the queue of match IDs filled.
    const { count } = await db.from("match_queue")
      .select("*", { count: "exact", head: true });
    if ((count ?? 0) < QUEUE_LOW) {
      let { data: players } = await db.from("collector_players")
        .select("puuid")
        .order("last_crawled", { ascending: true, nullsFirst: true })
        .limit(PLAYERS_PER_RUN);
      if (!players || players.length < PLAYERS_PER_RUN) {
        const ladder = await riot(
          `https://${platform}.api.riotgames.com/lol/league/v4/challengerleagues/by-queue/RANKED_SOLO_5x5`,
        );
        report.ladder = `HTTP ${ladder.status}`;
        if (ladder.ok) {
          const { entries } = await ladder.json() as {
            entries: { puuid?: string; summonerId?: string }[];
          };
          report.ladder += `, ${entries.length} entries`;
          let puuids = entries.map((e) => e.puuid).filter((p): p is string => !!p);
          if (puuids.length === 0) {
            // Older ladder answers have no puuid: look a few players up.
            report.ladder += ", no puuid: using summoner-v4";
            for (const e of entries.slice(0, PLAYERS_PER_RUN)) {
              if (!e.summonerId) continue;
              const s = await riot(
                `https://${platform}.api.riotgames.com/lol/summoner/v4/summoners/${e.summonerId}`,
              );
              if (s.ok) puuids.push((await s.json()).puuid);
            }
          }
          puuids = [...new Set(puuids)];
          if (puuids.length > 0) {
            const { error } = await db.from("collector_players").upsert(
              puuids.map((puuid) => ({ puuid })),
              { onConflict: "puuid", ignoreDuplicates: true },
            );
            if (error) report.problem = `players: ${error.message}`;
          }
          ({ data: players } = await db.from("collector_players")
            .select("puuid")
            .order("last_crawled", { ascending: true, nullsFirst: true })
            .limit(PLAYERS_PER_RUN));
        } else {
          report.problem = `Riot ladder: ${(await ladder.text()).slice(0, 120)}`;
        }
      }
      report.players = players?.length ?? 0;
      for (const { puuid } of players ?? []) {
        const r = await riot(
          `https://${region}.api.riotgames.com/lol/match/v5/matches/by-puuid/${puuid}/ids?queue=${RANKED_SOLO}&type=ranked&count=20`,
        );
        await db.from("collector_players")
          .update({ last_crawled: new Date().toISOString() }).eq("puuid", puuid);
        if (!r.ok) continue;
        const ids = await r.json() as string[];
        if (ids.length === 0) continue;
        const { data: known } = await db.from("collected_matches")
          .select("match_id").in("match_id", ids);
        const seen = new Set((known ?? []).map((k) => k.match_id));
        const fresh = ids.filter((id) => !seen.has(id)).map((match_id) => ({ match_id }));
        await db.from("match_queue").upsert(fresh, { onConflict: "match_id", ignoreDuplicates: true });
        report.queued += fresh.length;
      }
    }

    // 2. Read queued matches until the budget is spent.
    const { data: queued } = await db.from("match_queue")
      .select("match_id").order("added_at").limit(BUDGET);
    for (const { match_id } of queued ?? []) {
      const r = await riot(`https://${region}.api.riotgames.com/lol/match/v5/matches/${match_id}`);
      done.push(match_id); // also drops matches Riot no longer has
      if (!r.ok) { report.skipped++; continue; }
      const { info } = await r.json();
      if (info.queueId !== RANKED_SOLO || info.gameDuration < MIN_GAME_SECONDS) {
        report.skipped++;
        continue;
      }
      const patch = String(info.gameVersion).split(".").slice(0, 2).join(".");
      for (const p of info.participants) {
        if (p.puuid) newPlayers.add(p.puuid);
        const owned = new Set(
          [p.item0, p.item1, p.item2, p.item3, p.item4, p.item5].filter((i: number) => i > 0),
        );
        const opponent = info.participants.find((o: { teamId: number; teamPosition: string }) =>
          o.teamId !== p.teamId && p.teamPosition && o.teamPosition === p.teamPosition
        );
        for (const item of owned) {
          add(items, `${patch}|${p.championId}|${item}`, p.win);
          if (opponent) {
            add(matchups, `${patch}|${p.championId}|${opponent.championId}|${item}`, p.win);
          }
        }
      }
      report.matches++;
    }
  } catch (e) {
    // Out of budget, or Riot did not answer: keep what this run collected.
    report.stoppedEarly = true;
    if (!(e instanceof OutOfBudget)) report.problem = String(e);
  }

  // 3. Save everything from this run in one transaction.
  if (done.length > 0) {
    const { error } = await db.rpc("record_match_stats", {
      match_ids: done,
      item_rows: [...items].map(([k, c]) => {
        const [patch, champion, item] = k.split("|");
        return { patch, champion, item, ...c };
      }),
      matchup_rows: [...matchups].map(([k, c]) => {
        const [patch, champion, opponent, item] = k.split("|");
        return { patch, champion, opponent, item, ...c };
      }),
    });
    if (error) return json({ message: error.message, report }, 500);
  }
  if (newPlayers.size > 0) {
    await db.from("collector_players").upsert(
      [...newPlayers].slice(0, 200).map((puuid) => ({ puuid })),
      { onConflict: "puuid", ignoreDuplicates: true },
    );
  }

  report.requests = used;
  return json(report);
});
