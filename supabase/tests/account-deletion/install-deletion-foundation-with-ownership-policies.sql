-- W09 account deletion database foundation. Leave every deletion route as-is.
begin;
set local lock_timeout = '5s';
set local statement_timeout = '30s';

do $$
begin
  if to_regprocedure('public.close_and_list_guarded_account_upload_dispatches(uuid)') is null
    or (select count(*) from pg_policy where polrelid = 'storage.objects'::regclass
        and polname in ('uploads require canonical writer for insert',
                        'uploads require canonical writer for update')
        and not polpermissive) <> 2 then
    raise exception 'Guarded upload cutover must already be active';
  end if;
  if to_regnamespace('execute_deletion_guard') is not null
    or to_regnamespace('execute_deletion_private') is not null then
    raise exception 'Deletion foundation differs from reviewed baseline';
  end if;
end;
$$;

-- Source: 20261117000000_guard_entity_ownership.sql
-- Intersect the existing entity policies with authoritative UUID ownership.
-- Legacy email matching is limited to rows without a UUID and with consistent
-- attribution. Existing policies still decide which operations are granted.
do $$
declare
  entity text;
  email_claim constant text := $expr$(select auth.jwt() ->> 'email')$expr$;
  ownership_guard text;
  entity_tables constant text[] := array[
    'ai_plans', 'custom_checklist_items', 'daily_logs', 'food_logs', 'goals',
    'goal_progress_entries', 'injury_profiles', 'meal_plans', 'nutrition_profiles',
    'readiness_check_ins', 'saved_recipes', 'app_users', 'user_ai_contexts',
    'user_page_layouts', 'user_profiles', 'user_subscriptions', 'workout_logs',
    'workout_plans', 'workout_profiles'
  ];
begin
  foreach entity in array entity_tables loop
    ownership_guard := format($policy$
      (select auth.role()) = 'service_role'
      or (
        (select auth.uid()) is not null
        and (
          owner_id = (select auth.uid())
          or (
            owner_id is null
            and nullif(%1$s, '') is not null
            and %1$s in (owner_email, created_by, user_email)
            and coalesce(nullif(owner_email, ''), %1$s) = %1$s
            and coalesce(nullif(created_by, ''), %1$s) = %1$s
            and coalesce(nullif(user_email, ''), %1$s) = %1$s
            %2$s
          )
        )
      )
    $policy$, email_claim, case when entity = 'user_subscriptions'
      then format('and coalesce(nullif(data ->> %L, %L), %s) = %s',
                  'user_id', '', email_claim, email_claim)
      else ''
    end);

    execute format(
      'create policy "entity ownership guard" on public.%I
       as restrictive for all to public using (%s) with check (%s)',
      entity, ownership_guard, ownership_guard
    );
  end loop;
end;
$$;

-- Source: owned-entity-auth-guard.sql
do $$
declare
  entity text;
  entity_tables constant text[] := array[
    'ai_plans', 'app_users', 'custom_checklist_items', 'daily_logs', 'food_logs',
    'goal_progress_entries', 'goals', 'injury_profiles', 'meal_plans',
    'nutrition_profiles', 'readiness_check_ins', 'saved_recipes', 'user_ai_contexts',
    'user_page_layouts', 'user_profiles', 'user_subscriptions', 'workout_logs',
    'workout_plans', 'workout_profiles'
  ];
begin
  foreach entity in array entity_tables loop
    execute format(
      'alter table public.%I
         add constraint account_deletion_live_owner
         foreign key (owner_id) references auth.users (id)
         on delete restrict not valid',
      entity
    );
  end loop;
end;
$$;

-- Source: authenticated-legacy-owner-guard.sql
create function public.pin_authenticated_legacy_entity_owner()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog
as $$
declare
  actor_id uuid := auth.uid();
  actor_email text := nullif(auth.jwt() ->> 'email', '');
begin
  -- RLS checks the final NEW row after BEFORE triggers. Preserve the complete
  -- legacy predicate before replacing the null with an authoritative UUID.
  if actor_id is null or actor_email is null
     or (actor_email in (new.owner_email, new.created_by, new.user_email)) is not true
     or coalesce(nullif(new.owner_email, ''), actor_email) <> actor_email
     or coalesce(nullif(new.created_by, ''), actor_email) <> actor_email
     or coalesce(nullif(new.user_email, ''), actor_email) <> actor_email
     or (tg_table_name = 'user_subscriptions'
         and coalesce(nullif(new.data ->> 'user_id', ''), actor_email) <> actor_email)
  then
    raise exception using errcode = '42501', message = 'Legacy entity ownership is inconsistent';
  end if;

  new.owner_id := actor_id;
  return new;
end;
$$;

revoke execute on function public.pin_authenticated_legacy_entity_owner()
  from public, anon, authenticated, service_role;

do $$
declare
  entity text;
  relation regclass;
  entity_tables constant text[] := array[
    'ai_plans', 'app_users', 'custom_checklist_items', 'daily_logs', 'food_logs',
    'goal_progress_entries', 'goals', 'injury_profiles', 'meal_plans',
    'nutrition_profiles', 'readiness_check_ins', 'saved_recipes', 'user_ai_contexts',
    'user_page_layouts', 'user_profiles', 'user_subscriptions', 'workout_logs',
    'workout_plans', 'workout_profiles'
  ];
begin
  foreach entity in array entity_tables loop
    relation := format('public.%I', entity)::regclass;
    if not exists (
      select 1 from pg_catalog.pg_constraint
      where conname = 'account_deletion_live_owner' and conrelid = relation
        and confrelid = 'auth.users'::regclass and contype = 'f'
        and confdeltype = 'r' and not condeferrable
        and conkey = (select array[attnum] from pg_catalog.pg_attribute
                       where attrelid = relation and attname = 'owner_id' and not attisdropped)
        and confkey = (select array[attnum] from pg_catalog.pg_attribute
                        where attrelid = 'auth.users'::regclass and attname = 'id' and not attisdropped)
    ) then
      raise exception 'Apply the UUID deletion guard before binding legacy writes on %', relation;
    end if;

    execute format(
      'create trigger pin_authenticated_legacy_owner
       before insert or update on public.%I for each row
       when (new.owner_id is null and current_user = ''authenticated'')
       execute function public.pin_authenticated_legacy_entity_owner()',
      entity
    );
  end loop;
end;
$$;

-- Source: live-auth-legacy-policy.sql
create schema execute_deletion_guard;
revoke all on schema execute_deletion_guard from public, anon, authenticated, service_role;
grant usage on schema execute_deletion_guard to authenticated;

-- The caller cannot supply an ID or read auth.users directly.
create function execute_deletion_guard.current_auth_owner_exists()
returns boolean
language sql
stable
security definer
set search_path = pg_catalog
as $$
  select exists (
    select from auth.users as owner where owner.id = (select auth.uid())
  );
$$;

revoke all on function execute_deletion_guard.current_auth_owner_exists()
  from public, anon, authenticated, service_role;
grant execute on function execute_deletion_guard.current_auth_owner_exists() to authenticated;

do $$
declare
  entity text;
  entity_tables constant text[] := array[
    'ai_plans', 'app_users', 'custom_checklist_items', 'daily_logs', 'food_logs',
    'goal_progress_entries', 'goals', 'injury_profiles', 'meal_plans',
    'nutrition_profiles', 'readiness_check_ins', 'saved_recipes', 'user_ai_contexts',
    'user_page_layouts', 'user_profiles', 'user_subscriptions', 'workout_logs',
    'workout_plans', 'workout_profiles'
  ];
  live_legacy_owner constant text :=
    'owner_id is not null or (select execute_deletion_guard.current_auth_owner_exists())';
begin
  foreach entity in array entity_tables loop
    if not exists (
      select from pg_catalog.pg_policy
      where polname = 'entity ownership guard' and not polpermissive
        and polrelid = format('public.%I', entity)::regclass
    ) then
      raise exception 'Apply the E58 entity ownership guard before liveness on %', entity;
    end if;

    execute format(
      'create policy "live auth for legacy entities" on public.%I
       as restrictive for all to authenticated using (%s) with check (%s)',
      entity, live_legacy_owner, live_legacy_owner
    );
  end loop;
end;
$$;

-- Source: retired-stripe-subscription-guard.sql
create schema if not exists execute_deletion_private;
revoke all on schema execute_deletion_private from public, anon, authenticated, service_role;
create table execute_deletion_private.retired_stripe_subscription (
  fingerprint bytea primary key
);
revoke all on execute_deletion_private.retired_stripe_subscription
  from public, anon, authenticated, service_role;

create function execute_deletion_private.stripe_subscription_fingerprints(p_data jsonb)
returns setof bytea
language sql immutable
set search_path = pg_catalog, pg_temp
as $$
  select distinct sha256(convert_to(id, 'UTF8'))
  from (
    select p_data->>'stripe_subscription_id' as id
    union all
    select value #>> '{}'
    from jsonb_array_elements(
      case when jsonb_typeof(p_data->'stripe_subscription_ids') = 'array'
        then p_data->'stripe_subscription_ids' else '[]'::jsonb end
    ) as links(value)
    where jsonb_typeof(value) = 'string'
  ) as candidates
  where id ~ '^sub_[A-Za-z0-9_]+$' and length(id) <= 1000
$$;

create function execute_deletion_private.reject_retired_stripe_subscription()
returns trigger
language plpgsql security definer
set search_path = pg_catalog, pg_temp
as $$
begin
  -- The supported provider and PostgREST writes use READ COMMITTED. A fixed
  -- snapshot taken before the retirement lock could otherwise hide a marker.
  if exists (select from execute_deletion_private.stripe_subscription_fingerprints(new.data)) then
    if current_setting('transaction_isolation') not in ('read committed', 'read uncommitted') then
      raise exception 'Stripe projection requires a fresh snapshot' using errcode = 'PT409';
    end if;
    if exists (
      select from execute_deletion_private.stripe_subscription_fingerprints(new.data) as ref(fingerprint)
      join execute_deletion_private.retired_stripe_subscription retired
        on retired.fingerprint = ref.fingerprint
    ) then
      raise exception 'Stripe projection includes a retired subscription' using errcode = '23514';
    end if;
  end if;
  return new;
end;
$$;

create trigger reject_retired_stripe_subscription_insert
  before insert on public.user_subscriptions
  for each row execute function execute_deletion_private.reject_retired_stripe_subscription();
create trigger reject_retired_stripe_subscription_update
  before update of data on public.user_subscriptions
  for each row execute function execute_deletion_private.reject_retired_stripe_subscription();

create function public.retire_account_stripe_subscription_rows(
  p_owner_id uuid, p_email text, p_rows jsonb
)
returns integer
language plpgsql security definer
set search_path = pg_catalog, pg_temp
set lock_timeout = '5s'
as $$
declare
  expected jsonb;
  existing_row public.user_subscriptions%rowtype;
  removed integer := 0;
begin
  if p_owner_id is null or jsonb_typeof(p_rows) is distinct from 'array'
     or jsonb_array_length(p_rows) > 100 then
    raise exception 'Invalid subscription deletion request' using errcode = '22023';
  end if;
  if jsonb_array_length(p_rows) = 0 then
    return 0;
  end if;
  perform 1 from auth.users
    where id = p_owner_id and email is not distinct from p_email
    for share;
  if not found then
    raise exception 'Account identity changed during deletion' using errcode = 'PT409';
  end if;
  -- A writer that commits first is visible to the snapshot check below. A
  -- writer arriving second cannot enter the trigger until markers are durable.
  lock table public.user_subscriptions in exclusive mode;
  for expected in select value from jsonb_array_elements(p_rows)
  loop
    if jsonb_typeof(expected) is distinct from 'object'
       or not (expected ?& array['id', 'owner_id', 'owner_email', 'created_by', 'user_email',
                                'legacy_user_id', 'stripe_id', 'stripe_ids_json']) then
      raise exception 'Invalid subscription deletion snapshot' using errcode = '22023';
    end if;
    select * into existing_row from public.user_subscriptions
      where id = (expected->>'id')::uuid;
    if not found
       or existing_row.owner_id is distinct from (expected->>'owner_id')::uuid
       or (existing_row.data->>'stripe_subscription_id') is distinct from (expected->>'stripe_id')
       or (existing_row.data->'stripe_subscription_ids') is distinct from
          (expected->>'stripe_ids_json')::jsonb
       or (existing_row.owner_id is not null and existing_row.owner_id <> p_owner_id)
       or (existing_row.owner_id is null and (
         nullif(p_email, '') is null
         or existing_row.owner_email is distinct from expected->>'owner_email'
         or existing_row.created_by is distinct from expected->>'created_by'
         or existing_row.user_email is distinct from expected->>'user_email'
         or (existing_row.data->>'user_id') is distinct from expected->>'legacy_user_id'
         or not coalesce(p_email = any(array[existing_row.owner_email, existing_row.created_by, existing_row.user_email,
                                             existing_row.data->>'user_id']), false)
         or exists (
           select from unnest(array[existing_row.owner_email, existing_row.created_by, existing_row.user_email,
                                    existing_row.data->>'user_id']) as identities(value)
           where nullif(value, '') is not null and value <> p_email
         )
       )) then
      raise exception 'Subscription changed during account deletion' using errcode = 'PT409';
    end if;
    insert into execute_deletion_private.retired_stripe_subscription (fingerprint)
      select execute_deletion_private.stripe_subscription_fingerprints(existing_row.data)
      on conflict do nothing;
    delete from public.user_subscriptions where id = existing_row.id;
    if not found then
      raise exception 'Subscription deletion was incomplete' using errcode = 'PT409';
    end if;
    removed := removed + 1;
  end loop;
  return removed;
end;
$$;

revoke all on function public.retire_account_stripe_subscription_rows(uuid, text, jsonb)
  from public, anon, authenticated;
grant execute on function public.retire_account_stripe_subscription_rows(uuid, text, jsonb)
  to service_role;
revoke all on function execute_deletion_private.stripe_subscription_fingerprints(jsonb)
  from public, anon, authenticated, service_role;
revoke all on function execute_deletion_private.reject_retired_stripe_subscription()
  from public, anon, authenticated, service_role;
notify pgrst, 'reload schema';

commit;
