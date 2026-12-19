-- Lets a signed-in visitor delete their own account (store policy requirement).
-- Favorites, history and profile follow through ON DELETE CASCADE. The shared demo account is protected.
begin;
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '28000';
  end if;
  if exists (select 1 from auth.users where id = uid and email = 'demo@museum-ar.test') then
    raise exception 'demo_account' using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;
revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
commit;
