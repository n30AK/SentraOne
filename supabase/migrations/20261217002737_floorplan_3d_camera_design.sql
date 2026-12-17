-- Persist one private floor plan per project and enforce organization-scoped storage access.
alter table public.cameras
  add column heading_deg numeric(6,2) not null default 0 check (heading_deg >= 0 and heading_deg < 360);

create table public.floor_plans (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid not null,
  name text not null,
  storage_path text not null unique,
  width_m numeric(8,2) not null default 20 check (width_m > 0 and width_m <= 10000),
  depth_m numeric(8,2) not null default 15 check (depth_m > 0 and depth_m <= 10000),
  image_width_px integer,
  image_height_px integer,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(project_id),
  constraint floor_plans_project_org_fk foreign key(project_id, organization_id) references public.projects(id, organization_id) on delete cascade
);
create index floor_plans_org_project_idx on public.floor_plans(organization_id, project_id);
alter table public.floor_plans enable row level security;
create policy floor_plans_select_member on public.floor_plans for select to authenticated using (public.is_org_member(organization_id));
create policy floor_plans_insert_editor on public.floor_plans for insert to authenticated with check (public.is_org_editor(organization_id) and created_by = auth.uid());
create policy floor_plans_update_editor on public.floor_plans for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));
create policy floor_plans_delete_editor on public.floor_plans for delete to authenticated using (public.is_org_editor(organization_id));
grant select, insert, update, delete on public.floor_plans to authenticated;

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('floor-plans', 'floor-plans', false, 15728640, array['image/png','image/jpeg','image/webp'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create policy floor_plan_objects_select on storage.objects for select to authenticated
using (bucket_id = 'floor-plans' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then public.is_org_member(((storage.foldername(name))[1])::uuid) else false end);
create policy floor_plan_objects_insert on storage.objects for insert to authenticated
with check (bucket_id = 'floor-plans' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then public.is_org_editor(((storage.foldername(name))[1])::uuid) else false end);
create policy floor_plan_objects_update on storage.objects for update to authenticated
using (bucket_id = 'floor-plans' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then public.is_org_editor(((storage.foldername(name))[1])::uuid) else false end)
with check (bucket_id = 'floor-plans' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then public.is_org_editor(((storage.foldername(name))[1])::uuid) else false end);
create policy floor_plan_objects_delete on storage.objects for delete to authenticated
using (bucket_id = 'floor-plans' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then public.is_org_editor(((storage.foldername(name))[1])::uuid) else false end);
