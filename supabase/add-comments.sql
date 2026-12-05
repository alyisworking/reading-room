-- Club chat on each book page. Run once in Supabase > SQL Editor. Safe to run again.
create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  book_id text not null references public.books on delete cascade,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  body text not null check (char_length(body) between 1 and 2000),
  spoiler boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists comments_book_idx on public.comments (book_id, created_at);
alter table public.comments enable row level security;
revoke all on public.comments from anon;
grant select, insert, delete on public.comments to authenticated;

drop policy if exists "comments read" on public.comments;
create policy "comments read" on public.comments for select to authenticated using (public.is_member());
drop policy if exists "comments post" on public.comments;
create policy "comments post" on public.comments for insert to authenticated with check (public.is_member() and user_id = auth.uid());
drop policy if exists "comments delete" on public.comments;
create policy "comments delete" on public.comments for delete to authenticated using (user_id = auth.uid() or public.is_admin());

do $$ begin
  begin alter publication supabase_realtime add table public.comments; exception when duplicate_object then null; end;
end $$;
