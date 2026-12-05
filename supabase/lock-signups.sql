-- Only people with the club code can create an account.
-- Run once in Supabase > SQL Editor. Safe to run again.

-- Before an account is saved: check the club code sent with the sign-up, then remove it so it isn't stored.
create or replace function public.check_club_code() returns trigger
  language plpgsql security definer set search_path = public
as $$
begin
  if not exists (select 1 from public.club where code = coalesce(new.raw_user_meta_data->>'club_code', '')) then
    raise exception 'A valid club code is needed to join';
  end if;
  new.raw_user_meta_data := new.raw_user_meta_data - 'club_code';
  return new;
end $$;

-- After the account is saved: add them to the club (the very first member becomes the admin).
create or replace function public.add_new_member() returns trigger
  language plpgsql security definer set search_path = public
as $$
begin
  insert into public.members (user_id, nick, is_admin)
    values (new.id, left(coalesce(new.raw_user_meta_data->>'display_name', ''), 40), not exists (select 1 from public.members))
    on conflict (user_id) do nothing;
  return new;
end $$;

drop trigger if exists club_code_required on auth.users;
create trigger club_code_required before insert on auth.users for each row execute function public.check_club_code();
drop trigger if exists club_member_added on auth.users;
create trigger club_member_added after insert on auth.users for each row execute function public.add_new_member();

revoke execute on function public.check_club_code() from public, anon, authenticated;
revoke execute on function public.add_new_member() from public, anon, authenticated;
