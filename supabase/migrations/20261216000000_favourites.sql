-- Saved comparisons, one row per user and comparison.
-- Row-level security: every user can read, add and delete only their own rows.
-- Deleting the user (auth.users) deletes their rows too.

create table public.favourites (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  champion_id text not null check (char_length(champion_id) between 1 and 40),
  item_a text not null check (char_length(item_a) between 1 and 20),
  item_b text not null check (char_length(item_b) between 1 and 20),
  created_at timestamptz not null default now(),
  unique (user_id, champion_id, item_a, item_b)
);

alter table public.favourites enable row level security;

create policy "Read own favourites" on public.favourites
  for select to authenticated using ((select auth.uid()) = user_id);

create policy "Add own favourites" on public.favourites
  for insert to authenticated with check ((select auth.uid()) = user_id);

create policy "Delete own favourites" on public.favourites
  for delete to authenticated using ((select auth.uid()) = user_id);

-- The upsert in the app needs update permission on its own rows.
create policy "Update own favourites" on public.favourites
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Newer projects do not grant table access to the API roles automatically.
grant select, insert, update, delete on public.favourites to authenticated;
grant usage, select on all sequences in schema public to authenticated;
