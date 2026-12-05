-- Run once in Supabase > SQL Editor so each member's chosen look follows them to every device.
alter table public.members add column if not exists theme jsonb;
grant update (nick, goal, theme) on public.members to authenticated;
