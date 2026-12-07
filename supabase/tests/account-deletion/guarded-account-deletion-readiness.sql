-- Optional for the isolated guarded release candidate. Do not deploy to production.
begin;
set local lock_timeout = '5s';

create function public.guarded_account_deletion_readiness(p_entities text[])
returns boolean
language sql stable security definer
set search_path = pg_catalog, pg_temp
set statement_timeout = '5s'
as $$
  select cardinality(p_entities) = 19
    and (select count(distinct entity) from unnest(p_entities) as entities(entity)) = 19
    and not exists (
      select from unnest(p_entities) as entities(entity)
      left join pg_namespace n on n.nspname = 'public'
      left join pg_class c on c.relnamespace = n.oid and c.relname::text = entity
      where c.oid is null or not c.relrowsecurity
        or not exists (
          select from pg_constraint a
          where a.conrelid = c.oid and a.conname = 'account_deletion_live_owner'
            and a.confrelid = 'auth.users'::regclass and a.contype = 'f'
            and a.confdeltype = 'r' and not a.condeferrable
            and a.conkey = (select array[attnum] from pg_attribute
                            where attrelid = c.oid and attname = 'owner_id' and not attisdropped)
            and a.confkey = (select array[attnum] from pg_attribute
                             where attrelid = 'auth.users'::regclass and attname = 'id' and not attisdropped)
        )
        or not exists (
          select from pg_trigger t
          where t.tgrelid = c.oid and t.tgname = 'pin_authenticated_legacy_owner'
            and t.tgenabled in ('O', 'A')
            and t.tgfoid = to_regprocedure('public.pin_authenticated_legacy_entity_owner()')
        )
        or 2 <> (select count(*) from pg_policy p where p.polrelid = c.oid
                 and p.polname in ('entity ownership guard', 'live auth for legacy entities')
                 and not p.polpermissive and p.polcmd = '*')
    )
    and exists (
      select from pg_class where oid = 'storage.objects'::regclass and relrowsecurity
    )
    and exists (select from storage.buckets where id = 'uploads')
    and 2 = (
      select count(*) from pg_policy p
      where p.polrelid = 'storage.objects'::regclass and not p.polpermissive
        and p.polroles @> array['anon'::regrole::oid, 'authenticated'::regrole::oid]
        and p.polroles <@ array['anon'::regrole::oid, 'authenticated'::regrole::oid]
        and pg_get_expr(p.polwithcheck, p.polrelid) = '(bucket_id <> ''uploads''::text)'
        and (
          (p.polname = 'uploads require canonical writer for insert'
            and p.polcmd = 'a' and p.polqual is null)
          or (p.polname = 'uploads require canonical writer for update'
            and p.polcmd = 'w'
            and pg_get_expr(p.polqual, p.polrelid) = '(bucket_id <> ''uploads''::text)')
        )
    )
    and exists (
      select from pg_proc f
      where f.oid = to_regprocedure('public.close_and_list_guarded_account_upload_dispatches(uuid)')
        and has_function_privilege('service_role', f.oid, 'EXECUTE')
        and not has_function_privilege('authenticated', f.oid, 'EXECUTE')
        and not has_function_privilege('anon', f.oid, 'EXECUTE')
    );
$$;

revoke all on function public.guarded_account_deletion_readiness(text[])
  from public, anon, authenticated, service_role;
grant execute on function public.guarded_account_deletion_readiness(text[]) to service_role;

notify pgrst, 'reload schema';
commit;
