-- SentraOne initial schema: organization-scoped MVP with RLS enabled on every business table.
create extension if not exists pgcrypto;

create table public.user_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  email text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 2 and 120),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.organization_members (
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member','viewer')),
  joined_at timestamptz not null default now(),
  primary key (organization_id, user_id)
);

create or replace function public.is_org_member(target_org uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.organization_members m where m.organization_id = target_org and m.user_id = auth.uid()) $$;

create or replace function public.is_org_admin(target_org uuid)
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.organization_members m where m.organization_id = target_org and m.user_id = auth.uid() and m.role in ('owner','admin')) $$;

revoke all on function public.is_org_member(uuid) from public;
revoke all on function public.is_org_admin(uuid) from public;
grant execute on function public.is_org_member(uuid), public.is_org_admin(uuid) to authenticated;

create or replace function public.handle_new_auth_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.user_profiles(user_id, display_name, email)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''), coalesce(new.email, ''))
  on conflict (user_id) do update set email = excluded.email;
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_auth_user();

create or replace function public.create_workspace(workspace_name text)
returns uuid language plpgsql security definer set search_path = public
as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if workspace_name is null or length(trim(workspace_name)) < 2 or length(trim(workspace_name)) > 120 then raise exception 'Workspace name must be 2–120 characters'; end if;
  insert into public.organizations(name, created_by) values (trim(workspace_name), auth.uid()) returning id into new_id;
  insert into public.organization_members(organization_id, user_id, role) values (new_id, auth.uid(), 'owner');
  return new_id;
end;
$$;
revoke all on function public.create_workspace(text) from public;
grant execute on function public.create_workspace(text) to authenticated;

create table public.clients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  email text,
  phone text,
  address text,
  created_at timestamptz not null default now(),
  unique(id, organization_id)
);

create table public.projects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  client_id uuid,
  title text not null check (length(trim(title)) between 2 and 180),
  location text not null default '',
  phase text not null default 'Perencanaan' check (phase in ('Lead','Survey','Desain','RAB','Instalasi','Serah terima','Perencanaan')),
  status text not null default 'Berjalan' check (status in ('Berjalan','Review','Selesai','Ditunda')),
  progress integer not null default 0 check (progress between 0 and 100),
  target_date date,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(id, organization_id),
  constraint projects_client_org_fk foreign key(client_id, organization_id) references public.clients(id, organization_id) on delete restrict
);

create table public.cameras (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid not null,
  name text not null,
  model text not null default 'IP Camera',
  resolution_mpx numeric(5,2) not null default 4 check (resolution_mpx > 0 and resolution_mpx <= 100),
  bitrate_mbps numeric(7,2) not null default 4 check (bitrate_mbps > 0 and bitrate_mbps <= 1000),
  horizontal_fov numeric(5,2) not null default 102 check (horizontal_fov > 0 and horizontal_fov <= 360),
  scene_width_m numeric(7,2) not null default 12 check (scene_width_m > 0 and scene_width_m <= 1000),
  retention_days integer not null default 30 check (retention_days between 1 and 365),
  zone text not null default '',
  x_percent numeric(5,2) not null default 50 check (x_percent between 0 and 100),
  y_percent numeric(5,2) not null default 50 check (y_percent between 0 and 100),
  created_at timestamptz not null default now(),
  constraint cameras_project_org_fk foreign key(project_id, organization_id) references public.projects(id, organization_id) on delete cascade
);

create table public.leads (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  company text not null,
  contact_name text not null default '',
  email text,
  phone text,
  source text not null default 'Lainnya',
  stage text not null default 'Baru' check (stage in ('Baru','Kualifikasi','Proposal','Negosiasi','Menang','Kalah')),
  estimated_value numeric(14,2) not null default 0 check (estimated_value >= 0),
  follow_up_date date,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now()
);

create table public.estimates (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid not null,
  title text not null default 'RAB Draft',
  items jsonb not null default '[]'::jsonb check (jsonb_typeof(items) = 'array'),
  subtotal numeric(14,2) not null default 0 check (subtotal >= 0),
  tax_rate numeric(5,2) not null default 11 check (tax_rate between 0 and 100),
  status text not null default 'Draft' check (status in ('Draft','Menunggu review','Disetujui','Ditolak')),
  created_by uuid not null default auth.uid() references auth.users(id),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique(id, organization_id),
  constraint estimates_project_org_fk foreign key(project_id, organization_id) references public.projects(id, organization_id) on delete cascade
);

create table public.approval_requests (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  estimate_id uuid not null,
  requested_by uuid not null default auth.uid() references auth.users(id),
  status text not null default 'Menunggu review' check (status in ('Menunggu review','Disetujui','Ditolak')),
  reviewer_id uuid references auth.users(id),
  note text not null default '',
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  constraint approvals_estimate_org_fk foreign key(estimate_id, organization_id) references public.estimates(id, organization_id) on delete cascade
);

create table public.activity_log (
  id bigint generated always as identity primary key,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index projects_org_created_idx on public.projects(organization_id, created_at desc);
create index cameras_project_idx on public.cameras(project_id);
create index leads_org_stage_idx on public.leads(organization_id, stage);
create index estimates_org_created_idx on public.estimates(organization_id, created_at desc);
create index activity_org_created_idx on public.activity_log(organization_id, created_at desc);

alter table public.user_profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.clients enable row level security;
alter table public.projects enable row level security;
alter table public.cameras enable row level security;
alter table public.leads enable row level security;
alter table public.estimates enable row level security;
alter table public.approval_requests enable row level security;
alter table public.activity_log enable row level security;

create policy profile_read_self on public.user_profiles for select to authenticated using (user_id = auth.uid());
create policy profile_update_self on public.user_profiles for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy org_read_member on public.organizations for select to authenticated using (public.is_org_member(id));
create policy member_read_workspace on public.organization_members for select to authenticated using (user_id = auth.uid() or public.is_org_member(organization_id));
create policy clients_select_member on public.clients for select to authenticated using (public.is_org_member(organization_id));
create policy clients_insert_member on public.clients for insert to authenticated with check (public.is_org_member(organization_id));
create policy clients_update_member on public.clients for update to authenticated using (public.is_org_member(organization_id)) with check (public.is_org_member(organization_id));
create policy clients_delete_admin on public.clients for delete to authenticated using (public.is_org_admin(organization_id));

create policy projects_select_member on public.projects for select to authenticated using (public.is_org_member(organization_id));
create policy projects_insert_member on public.projects for insert to authenticated with check (public.is_org_member(organization_id) and created_by = auth.uid());
create policy projects_update_member on public.projects for update to authenticated using (public.is_org_member(organization_id)) with check (public.is_org_member(organization_id));
create policy projects_delete_admin on public.projects for delete to authenticated using (public.is_org_admin(organization_id));

create policy cameras_select_member on public.cameras for select to authenticated using (public.is_org_member(organization_id));
create policy cameras_insert_member on public.cameras for insert to authenticated with check (public.is_org_member(organization_id));
create policy cameras_update_member on public.cameras for update to authenticated using (public.is_org_member(organization_id)) with check (public.is_org_member(organization_id));
create policy cameras_delete_member on public.cameras for delete to authenticated using (public.is_org_member(organization_id));

create policy leads_select_member on public.leads for select to authenticated using (public.is_org_member(organization_id));
create policy leads_insert_member on public.leads for insert to authenticated with check (public.is_org_member(organization_id) and created_by = auth.uid());
create policy leads_update_member on public.leads for update to authenticated using (public.is_org_member(organization_id)) with check (public.is_org_member(organization_id));
create policy leads_delete_member on public.leads for delete to authenticated using (public.is_org_member(organization_id));

create policy estimates_select_member on public.estimates for select to authenticated using (public.is_org_member(organization_id));
create policy estimates_insert_member on public.estimates for insert to authenticated with check (public.is_org_member(organization_id) and created_by = auth.uid());
create policy estimates_update_member on public.estimates for update to authenticated using (public.is_org_member(organization_id)) with check (public.is_org_member(organization_id));
create policy estimates_delete_admin on public.estimates for delete to authenticated using (public.is_org_admin(organization_id));

create policy approvals_select_member on public.approval_requests for select to authenticated using (public.is_org_member(organization_id));
create policy activity_select_member on public.activity_log for select to authenticated using (public.is_org_member(organization_id));
create policy activity_insert_member on public.activity_log for insert to authenticated with check (public.is_org_member(organization_id) and actor_id = auth.uid());

create or replace function public.guard_estimate_status()
returns trigger language plpgsql set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    if new.status <> 'Draft' then raise exception 'Estimates must start as Draft'; end if;
  elsif new.status is distinct from old.status and coalesce(current_setting('sentraone.allow_estimate_status', true), '') <> 'on' then
    raise exception 'Estimate status changes must use the approval workflow';
  end if;
  return new;
end;
$$;
create trigger guard_estimate_status_trigger before insert or update of status on public.estimates for each row execute procedure public.guard_estimate_status();

create or replace function public.request_estimate_review(estimate_id uuid)
returns uuid language plpgsql security definer set search_path = public
as $$
declare est public.estimates%rowtype; approval_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into est from public.estimates where id = estimate_id for update;
  if not found then raise exception 'Estimate not found'; end if;
  if not public.is_org_member(est.organization_id) then raise exception 'Workspace membership required'; end if;
  if est.status <> 'Draft' then raise exception 'Only Draft estimates can be submitted'; end if;
  insert into public.approval_requests(organization_id, estimate_id, requested_by) values (est.organization_id, est.id, auth.uid()) returning id into approval_id;
  perform set_config('sentraone.allow_estimate_status','on',true);
  update public.estimates set status = 'Menunggu review' where id = est.id;
  return approval_id;
end;
$$;
revoke all on function public.request_estimate_review(uuid) from public;
grant execute on function public.request_estimate_review(uuid) to authenticated;

create or replace function public.review_approval(request_id uuid, decision text, review_note text default '')
returns void language plpgsql security definer set search_path = public
as $$
declare req public.approval_requests%rowtype;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if decision not in ('Disetujui','Ditolak') then raise exception 'Invalid decision'; end if;
  select * into req from public.approval_requests where id = request_id for update;
  if not found then raise exception 'Approval request not found'; end if;
  if not public.is_org_admin(req.organization_id) then raise exception 'Only workspace admins can review approvals'; end if;
  if req.status <> 'Menunggu review' then raise exception 'Request has already been reviewed'; end if;
  update public.approval_requests set status = decision, reviewer_id = auth.uid(), note = coalesce(review_note,''), reviewed_at = now() where id = request_id;
  perform set_config('sentraone.allow_estimate_status','on',true);
  update public.estimates set status = decision, reviewed_by = auth.uid(), reviewed_at = now() where id = req.estimate_id;
end;
$$;
revoke all on function public.review_approval(uuid,text,text) from public;
grant execute on function public.review_approval(uuid,text,text) to authenticated;

grant select, update on public.user_profiles to authenticated;
grant select on public.organizations, public.organization_members to authenticated;
grant select, insert, update, delete on public.clients, public.projects, public.cameras, public.leads, public.estimates to authenticated;
grant select on public.approval_requests to authenticated;
grant select, insert on public.activity_log to authenticated;
grant usage, select on sequence public.activity_log_id_seq to authenticated;
