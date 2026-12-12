-- Reading plans: each member's own list of books they mean to read in a year, grouped by month.
-- Run once in Supabase > SQL Editor. Safe to run again. Doesn't touch books, shelves or reviews.
create table if not exists public.plans (
  user_id uuid not null references auth.users on delete cascade,
  year int not null check (year between 2000 and 2100),
  items jsonb not null default '[]' check (jsonb_typeof(items) = 'array' and jsonb_array_length(items) <= 200),
  updated_at timestamptz not null default now(),
  primary key (user_id, year)
);
alter table public.plans enable row level security;
revoke all on public.plans from anon;
grant select, insert, update, delete on public.plans to authenticated;

-- Each TBR list is private: only its owner can see it or change it.
drop policy if exists "plans read" on public.plans;
create policy "plans read" on public.plans for select to authenticated using (user_id = auth.uid() and public.is_member());
drop policy if exists "plans write own" on public.plans;
create policy "plans write own" on public.plans for all to authenticated
  using (user_id = auth.uid() and public.is_member()) with check (user_id = auth.uid() and public.is_member());

do $$ begin
  begin alter publication supabase_realtime add table public.plans; exception when duplicate_object then null; end;
end $$;
