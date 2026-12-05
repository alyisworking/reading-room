-- Profile photos. Run once in Supabase > SQL Editor. Safe to run again.
alter table public.members add column if not exists avatar_url text check (avatar_url is null or char_length(avatar_url) <= 500);
alter table public.members add column if not exists theme jsonb;
grant update (nick, goal, theme, avatar_url) on public.members to authenticated;
