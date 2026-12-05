-- The Reading Room: database setup.
-- Paste all of this into Supabase > SQL Editor > New query, change the club code on the marked line, and press Run.

-- 1. The club code people need to join. CHANGE IT before you run this.
create table if not exists public.club (
  id int primary key default 1 check (id = 1),
  code text not null
);
insert into public.club (id, code) values (1, 'CHANGE-ME-TO-A-SECRET-CODE')
  on conflict (id) do update set code = excluded.code;
alter table public.club enable row level security;   -- no policies: nobody can read the code through the app

-- 2. Tables
create table if not exists public.members (
  user_id uuid primary key references auth.users on delete cascade,
  nick text not null default '' check (char_length(nick) <= 40),
  goal int not null default 24 check (goal between 1 and 999),
  is_admin boolean not null default false,
  theme jsonb,
  avatar_url text check (avatar_url is null or char_length(avatar_url) <= 500),
  joined_at timestamptz not null default now()
);
create table if not exists public.books (
  id text primary key check (id ~ '^[a-z0-9]{6,40}$'),
  data jsonb not null default '{}',
  added_by uuid references auth.users on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.entries (
  user_id uuid not null references auth.users on delete cascade,
  book_id text not null references public.books on delete cascade,
  data jsonb not null default '{}',
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id)
);

alter table public.members add column if not exists theme jsonb;   -- for databases set up before themes existed

-- 3. Helpers
create or replace function public.is_member() returns boolean
  language sql stable security definer set search_path = public
  as $$ select exists (select 1 from members where user_id = auth.uid()) $$;
create or replace function public.is_admin() returns boolean
  language sql stable security definer set search_path = public
  as $$ select exists (select 1 from members where user_id = auth.uid() and is_admin) $$;

-- Joining: checks the club code. The very first person to join becomes the admin.
create or replace function public.join_club(club_code text, display_name text) returns boolean
  language plpgsql security definer set search_path = public
as $$
declare first_member boolean;
begin
  if auth.uid() is null then return false; end if;
  if not exists (select 1 from club where code = club_code) then return false; end if;
  select not exists (select 1 from members) into first_member;
  insert into members (user_id, nick, is_admin)
    values (auth.uid(), left(coalesce(display_name, ''), 40), first_member)
    on conflict (user_id) do update set nick = excluded.nick;
  return true;
end $$;
revoke execute on function public.join_club(text, text) from public, anon;
grant execute on function public.join_club(text, text) to authenticated;

-- 3b. Then also run supabase/lock-signups.sql (club code required to sign up), supabase/add-comments.sql (club chat). add-themes.sql and add-photos.sql are only for databases set up before those features.

-- 4. Who can do what
alter table public.members enable row level security;
alter table public.books   enable row level security;
alter table public.entries enable row level security;

drop policy if exists "members read" on public.members;
create policy "members read" on public.members for select to authenticated using (public.is_member());
drop policy if exists "members edit self" on public.members;
create policy "members edit self" on public.members for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke all on public.members, public.books, public.entries, public.club from anon;
grant select on public.members to authenticated;
grant select, insert, update, delete on public.books, public.entries to authenticated;
revoke all on public.club from authenticated;
revoke update on public.members from authenticated;
grant update (nick, goal, theme, avatar_url) on public.members to authenticated;   -- nobody can make themselves admin

drop policy if exists "books read" on public.books;
create policy "books read" on public.books for select to authenticated using (public.is_member());
drop policy if exists "books add" on public.books;
create policy "books add" on public.books for insert to authenticated with check (public.is_member() and added_by = auth.uid());
drop policy if exists "books edit" on public.books;
create policy "books edit" on public.books for update to authenticated using (public.is_member()) with check (public.is_member());
drop policy if exists "books delete" on public.books;
create policy "books delete" on public.books for delete to authenticated using (public.is_admin() or added_by = auth.uid());

drop policy if exists "entries read" on public.entries;
create policy "entries read" on public.entries for select to authenticated using (public.is_member());
drop policy if exists "entries write own" on public.entries;
create policy "entries write own" on public.entries for all to authenticated
  using (user_id = auth.uid() and public.is_member()) with check (user_id = auth.uid() and public.is_member());

-- 5. Photos (covers and spines). Anyone with a photo's link can view it; only members can upload, into their own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('covers', 'covers', true, 8388608, array['image/png','image/jpeg','image/webp','image/gif'])
  on conflict (id) do nothing;
drop policy if exists "covers upload" on storage.objects;
create policy "covers upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'covers' and public.is_member() and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "covers delete own" on storage.objects;
create policy "covers delete own" on storage.objects for delete to authenticated
  using (bucket_id = 'covers' and (storage.foldername(name))[1] = auth.uid()::text);

-- 6. Live updates, so new reviews appear without refreshing
do $$ begin
  begin alter publication supabase_realtime add table public.books;   exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.entries; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.members; exception when duplicate_object then null; end;
end $$;
