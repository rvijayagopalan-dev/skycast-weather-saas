-- Supporting indexes for foreign keys introduced by the SkyCast Enterprise foundation.
create index if not exists organizations_created_by_idx
  on weather_saas.organizations(created_by);
create index if not exists organization_invitations_invited_by_idx
  on weather_saas.organization_invitations(invited_by);
create index if not exists weather_cache_location_id_idx
  on weather_saas.weather_cache(location_id);
