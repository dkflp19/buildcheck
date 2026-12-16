-- Win rates from real ranked games, collected by the collect-matches function.
--
-- item_stats: how often a champion won when it had finished an item.
-- matchup_item_stats: the same, but only against one lane opponent.
-- Signed-in users can read the statistics. Only the server (service role)
-- writes them; the collector's own tables have no policies at all.

create table public.item_stats (
  patch text not null,               -- '16.24'
  champion_key int not null,         -- Riot's numeric champion ID
  item_id int not null,
  games int not null default 0,
  wins int not null default 0,
  primary key (patch, champion_key, item_id)
);

create table public.matchup_item_stats (
  patch text not null,
  champion_key int not null,
  opponent_key int not null,         -- the enemy in the same position
  item_id int not null,
  games int not null default 0,
  wins int not null default 0,
  primary key (patch, champion_key, opponent_key, item_id)
);

create table public.collected_matches (
  match_id text primary key,
  collected_at timestamptz not null default now()
);

create table public.match_queue (
  match_id text primary key,
  added_at timestamptz not null default now()
);

create table public.collector_players (
  puuid text primary key,
  last_crawled timestamptz
);

alter table public.item_stats enable row level security;
alter table public.matchup_item_stats enable row level security;
alter table public.collected_matches enable row level security;
alter table public.match_queue enable row level security;
alter table public.collector_players enable row level security;

create policy "Signed-in users read item stats" on public.item_stats
  for select to authenticated using (true);
create policy "Signed-in users read matchup stats" on public.matchup_item_stats
  for select to authenticated using (true);

-- Adds one batch of matches in one transaction: the matches are marked as
-- collected, their counts are added, and they leave the queue.
create function public.record_match_stats(
  match_ids text[],
  item_rows jsonb,
  matchup_rows jsonb
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.collected_matches (match_id)
  select unnest(match_ids)
  on conflict do nothing;

  insert into public.item_stats (patch, champion_key, item_id, games, wins)
  select r->>'patch', (r->>'champion')::int, (r->>'item')::int,
         (r->>'games')::int, (r->>'wins')::int
  from jsonb_array_elements(item_rows) as r
  on conflict (patch, champion_key, item_id) do update
    set games = public.item_stats.games + excluded.games,
        wins = public.item_stats.wins + excluded.wins;

  insert into public.matchup_item_stats
    (patch, champion_key, opponent_key, item_id, games, wins)
  select r->>'patch', (r->>'champion')::int, (r->>'opponent')::int,
         (r->>'item')::int, (r->>'games')::int, (r->>'wins')::int
  from jsonb_array_elements(matchup_rows) as r
  on conflict (patch, champion_key, opponent_key, item_id) do update
    set games = public.matchup_item_stats.games + excluded.games,
        wins = public.matchup_item_stats.wins + excluded.wins;

  delete from public.match_queue where match_id = any (match_ids);
end;
$$;

revoke execute on function public.record_match_stats(text[], jsonb, jsonb)
  from public, anon, authenticated;

-- Newer projects do not grant table access to the API roles automatically.
grant select, insert, update, delete on
  public.collector_players, public.match_queue, public.collected_matches,
  public.item_stats, public.matchup_item_stats
  to service_role;
grant select on public.item_stats, public.matchup_item_stats to authenticated;
grant execute on function public.record_match_stats(text[], jsonb, jsonb)
  to service_role;
