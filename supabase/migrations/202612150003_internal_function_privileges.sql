-- Trigger helpers are invoked by PostgreSQL, not by visitor RPC requests.
-- Supabase can grant EXECUTE directly to visitor roles in addition to PUBLIC.
begin;
revoke execute on function public.create_profile() from public, anon, authenticated;
do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    execute 'revoke execute on function public.rls_auto_enable() from public, anon, authenticated';
  end if;
end;
$$;
commit;
