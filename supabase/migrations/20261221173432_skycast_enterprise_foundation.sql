-- SkyCast Enterprise 2.0 foundation
-- Shared tenancy, organization membership, tenant-scoped data, and audit foundation.
-- Existing user-owned data is migrated into a personal organization per user.

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create table if not exists weather_saas.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 2 and 120),
  slug text not null unique check (slug ~ '^[a-z0-9][a-z0-9-]{1,62}$'),
  status text not null default 'active' check (status in ('active','suspended','deleted')),
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists weather_saas.organization_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references weather_saas.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member','viewer')),
  status text not null default 'active' check (status in ('active','suspended','invited')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create index if not exists organization_memberships_user_idx
  on weather_saas.organization_memberships(user_id, status, organization_id);
create index if not exists organization_memberships_org_idx
  on weather_saas.organization_memberships(organization_id, status, role);

create table if not exists weather_saas.organization_invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references weather_saas.organizations(id) on delete cascade,
  email text not null check (length(trim(email)) between 3 and 320),
  role text not null default 'member' check (role in ('admin','member','viewer')),
  token_hash text not null unique,
  invited_by uuid not null references auth.users(id) on delete restrict,
  expires_at timestamptz not null,
  accepted_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists organization_invitations_org_email_idx
  on weather_saas.organization_invitations(organization_id, lower(email));

create table if not exists weather_saas.audit_logs (
  id bigint generated always as identity primary key,
  organization_id uuid references weather_saas.organizations(id) on delete set null,
  actor_user_id uuid references auth.users(id) on delete set null,
  action text not null,
  resource_type text not null,
  resource_id text,
  request_id text,
  ip_address inet,
  user_agent text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists audit_logs_org_created_idx
  on weather_saas.audit_logs(organization_id, created_at desc);
create index if not exists audit_logs_actor_created_idx
  on weather_saas.audit_logs(actor_user_id, created_at desc);

alter table weather_saas.saved_locations
  add column if not exists organization_id uuid references weather_saas.organizations(id) on delete cascade;
alter table weather_saas.weather_cache
  add column if not exists organization_id uuid references weather_saas.organizations(id) on delete cascade;

insert into weather_saas.organizations (name, slug, created_by)
select coalesce(nullif(split_part(u.email, '@', 1), ''), 'Personal workspace'),
       'personal-' || replace(u.id::text, '-', ''), u.id
from auth.users u
where not exists (
  select 1 from weather_saas.organization_memberships m where m.user_id = u.id
)
on conflict (slug) do nothing;

insert into weather_saas.organization_memberships (organization_id, user_id, role)
select o.id, o.created_by, 'owner'
from weather_saas.organizations o
where o.slug like 'personal-%'
on conflict (organization_id, user_id) do nothing;

update weather_saas.saved_locations sl
set organization_id = m.organization_id
from weather_saas.organization_memberships m
where m.user_id = sl.user_id and sl.organization_id is null;

update weather_saas.weather_cache wc
set organization_id = m.organization_id
from weather_saas.organization_memberships m
where m.user_id = wc.user_id and wc.organization_id is null;

alter table weather_saas.saved_locations alter column organization_id set not null;
alter table weather_saas.weather_cache alter column organization_id set not null;

create index if not exists saved_locations_org_idx
  on weather_saas.saved_locations(organization_id, created_at desc);
create index if not exists weather_cache_org_fetched_idx
  on weather_saas.weather_cache(organization_id, fetched_at desc);

create or replace function private.is_org_member(p_organization_id uuid)
returns boolean language sql stable security definer
set search_path = pg_catalog, weather_saas
as $$
  select exists (
    select 1 from weather_saas.organization_memberships m
    join weather_saas.organizations o on o.id = m.organization_id
    where m.organization_id = p_organization_id
      and m.user_id = auth.uid() and m.status = 'active' and o.status = 'active'
  );
$$;

create or replace function private.has_org_role(p_organization_id uuid, p_roles text[])
returns boolean language sql stable security definer
set search_path = pg_catalog, weather_saas
as $$
  select exists (
    select 1 from weather_saas.organization_memberships m
    join weather_saas.organizations o on o.id = m.organization_id
    where m.organization_id = p_organization_id
      and m.user_id = auth.uid() and m.status = 'active'
      and o.status = 'active' and m.role = any(p_roles)
  );
$$;

revoke all on function private.is_org_member(uuid) from public, anon;
revoke all on function private.has_org_role(uuid, text[]) from public, anon;
grant execute on function private.is_org_member(uuid) to authenticated;
grant execute on function private.has_org_role(uuid, text[]) to authenticated;

create or replace function private.create_organization(p_name text)
returns uuid language plpgsql security definer
set search_path = pg_catalog, weather_saas, private
as $$
declare
  v_user_id uuid := auth.uid();
  v_org_id uuid;
  v_slug text;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if p_name is null or length(trim(p_name)) < 2 or length(trim(p_name)) > 120 then
    raise exception 'Organization name must be between 2 and 120 characters' using errcode = '22023';
  end if;
  v_slug := 'org-' || replace(gen_random_uuid()::text, '-', '');
  insert into weather_saas.organizations(name, slug, created_by)
  values (trim(p_name), v_slug, v_user_id) returning id into v_org_id;
  insert into weather_saas.organization_memberships(organization_id, user_id, role)
  values (v_org_id, v_user_id, 'owner');
  return v_org_id;
end;
$$;
revoke all on function private.create_organization(text) from public, anon;
grant execute on function private.create_organization(text) to authenticated;

create or replace function private.bootstrap_personal_organization()
returns trigger language plpgsql security definer
set search_path = pg_catalog, weather_saas
as $$
declare
  v_org_id uuid;
  v_name text;
  v_slug text;
begin
  v_name := coalesce(nullif(split_part(coalesce(new.email, ''), '@', 1), ''), 'Personal workspace');
  v_slug := 'personal-' || replace(new.id::text, '-', '');
  insert into weather_saas.organizations(name, slug, created_by)
  values (v_name, v_slug, new.id)
  on conflict (slug) do update set slug = excluded.slug
  returning id into v_org_id;
  insert into weather_saas.organization_memberships(organization_id, user_id, role)
  values (v_org_id, new.id, 'owner')
  on conflict (organization_id, user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_personal_org on auth.users;
create trigger on_auth_user_created_personal_org
after insert on auth.users for each row
execute function private.bootstrap_personal_organization();

drop policy if exists "Users manage their saved locations" on weather_saas.saved_locations;
drop policy if exists "Users manage their weather cache" on weather_saas.weather_cache;

alter table weather_saas.organizations enable row level security;
alter table weather_saas.organization_memberships enable row level security;
alter table weather_saas.organization_invitations enable row level security;
alter table weather_saas.audit_logs enable row level security;
alter table weather_saas.saved_locations enable row level security;
alter table weather_saas.weather_cache enable row level security;

create policy organizations_select_member on weather_saas.organizations
for select to authenticated using (private.is_org_member(id));
create policy organizations_update_admin on weather_saas.organizations
for update to authenticated
using (private.has_org_role(id, array['owner','admin']))
with check (private.has_org_role(id, array['owner','admin']));

create policy memberships_select_self_or_admin on weather_saas.organization_memberships
for select to authenticated
using (user_id = (select auth.uid())
  or private.has_org_role(organization_id, array['owner','admin']));
create policy memberships_update_admin on weather_saas.organization_memberships
for update to authenticated
using (private.has_org_role(organization_id, array['owner','admin']))
with check (private.has_org_role(organization_id, array['owner','admin']) and role <> 'owner');

create policy invitations_select_admin on weather_saas.organization_invitations
for select to authenticated using (private.has_org_role(organization_id, array['owner','admin']));
create policy invitations_insert_admin on weather_saas.organization_invitations
for insert to authenticated
with check (private.has_org_role(organization_id, array['owner','admin'])
  and invited_by = (select auth.uid()));
create policy invitations_delete_admin on weather_saas.organization_invitations
for delete to authenticated using (private.has_org_role(organization_id, array['owner','admin']));

create policy audit_logs_select_admin on weather_saas.audit_logs
for select to authenticated using (private.has_org_role(organization_id, array['owner','admin']));

create policy saved_locations_select_org on weather_saas.saved_locations
for select to authenticated using (private.is_org_member(organization_id));
create policy saved_locations_insert_org on weather_saas.saved_locations
for insert to authenticated
with check (private.is_org_member(organization_id) and user_id = (select auth.uid()));
create policy saved_locations_update_org on weather_saas.saved_locations
for update to authenticated
using (private.has_org_role(organization_id, array['owner','admin','member']))
with check (private.has_org_role(organization_id, array['owner','admin','member'])
  and user_id = (select auth.uid()));
create policy saved_locations_delete_org on weather_saas.saved_locations
for delete to authenticated
using (private.has_org_role(organization_id, array['owner','admin','member']));

create policy weather_cache_select_org on weather_saas.weather_cache
for select to authenticated using (private.is_org_member(organization_id));
create policy weather_cache_insert_org on weather_saas.weather_cache
for insert to authenticated
with check (private.is_org_member(organization_id) and user_id = (select auth.uid()));
create policy weather_cache_update_org on weather_saas.weather_cache
for update to authenticated
using (private.has_org_role(organization_id, array['owner','admin','member']))
with check (private.has_org_role(organization_id, array['owner','admin','member'])
  and user_id = (select auth.uid()));
create policy weather_cache_delete_org on weather_saas.weather_cache
for delete to authenticated
using (private.has_org_role(organization_id, array['owner','admin','member']));

grant usage on schema weather_saas to authenticated;
grant select, update on weather_saas.organizations to authenticated;
grant select, update on weather_saas.organization_memberships to authenticated;
grant select, insert, delete on weather_saas.organization_invitations to authenticated;
grant select on weather_saas.audit_logs to authenticated;
grant select, insert, update, delete on weather_saas.saved_locations to authenticated;
grant select, insert, update, delete on weather_saas.weather_cache to authenticated;
grant execute on function private.create_organization(text) to authenticated;
