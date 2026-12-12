-- Extra security tightening. Run once in Supabase > SQL Editor after the other files. Safe to run again.
-- Changes no data and nothing you see in the app.

-- 1. TBR lists are private to their owner (other members can't read them, even through the API).
drop policy if exists "plans read" on public.plans;
create policy "plans read" on public.plans for select to authenticated
  using (user_id = auth.uid() and public.is_member());

-- 2. People who aren't signed in can't call the helper functions at all.
revoke execute on function public.is_member() from public, anon;
revoke execute on function public.is_admin() from public, anon;
revoke execute on function public.join_club(text, text) from public, anon;
grant execute on function public.is_member() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.join_club(text, text) to authenticated;

-- 3. Nobody outside the database owner can wipe a whole table in one go
--    (row-level rules don't apply to TRUNCATE, so take it away).
revoke truncate, trigger on all tables in schema public from anon, authenticated;
