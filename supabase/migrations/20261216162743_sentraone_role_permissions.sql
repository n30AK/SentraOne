-- Distinguish read-only workspace members from contributors before exposing team invitations.
create or replace function public.is_org_editor(target_org uuid)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.organization_members m
    where m.organization_id = target_org and m.user_id = auth.uid()
      and m.role in ('owner','admin','member')
  )
$$;
revoke all on function public.is_org_editor(uuid) from public;
grant execute on function public.is_org_editor(uuid) to authenticated;

 drop policy clients_insert_member on public.clients;
create policy clients_insert_member on public.clients for insert to authenticated with check (public.is_org_editor(organization_id));
drop policy clients_update_member on public.clients;
create policy clients_update_member on public.clients for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));

drop policy projects_insert_member on public.projects;
create policy projects_insert_member on public.projects for insert to authenticated with check (public.is_org_editor(organization_id) and created_by = auth.uid());
drop policy projects_update_member on public.projects;
create policy projects_update_member on public.projects for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));

drop policy cameras_insert_member on public.cameras;
create policy cameras_insert_member on public.cameras for insert to authenticated with check (public.is_org_editor(organization_id));
drop policy cameras_update_member on public.cameras;
create policy cameras_update_member on public.cameras for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));
drop policy cameras_delete_member on public.cameras;
create policy cameras_delete_member on public.cameras for delete to authenticated using (public.is_org_editor(organization_id));

drop policy leads_insert_member on public.leads;
create policy leads_insert_member on public.leads for insert to authenticated with check (public.is_org_editor(organization_id) and created_by = auth.uid());
drop policy leads_update_member on public.leads;
create policy leads_update_member on public.leads for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));
drop policy leads_delete_member on public.leads;
create policy leads_delete_member on public.leads for delete to authenticated using (public.is_org_editor(organization_id));

drop policy estimates_insert_member on public.estimates;
create policy estimates_insert_member on public.estimates for insert to authenticated with check (public.is_org_editor(organization_id) and created_by = auth.uid());
drop policy estimates_update_member on public.estimates;
create policy estimates_update_member on public.estimates for update to authenticated using (public.is_org_editor(organization_id)) with check (public.is_org_editor(organization_id));

drop policy activity_insert_member on public.activity_log;
create policy activity_insert_member on public.activity_log for insert to authenticated with check (public.is_org_editor(organization_id) and actor_id = auth.uid());

create or replace function public.request_estimate_review(estimate_id uuid)
returns uuid language plpgsql security definer set search_path = public
as $$
declare est public.estimates%rowtype; approval_id uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  select * into est from public.estimates where id = estimate_id for update;
  if not found then raise exception 'Estimate not found'; end if;
  if not public.is_org_editor(est.organization_id) then raise exception 'Workspace contributor membership required'; end if;
  if est.status <> 'Draft' then raise exception 'Only Draft estimates can be submitted'; end if;
  insert into public.approval_requests(organization_id, estimate_id, requested_by) values (est.organization_id, est.id, auth.uid()) returning id into approval_id;
  perform set_config('sentraone.allow_estimate_status','on',true);
  update public.estimates set status = 'Menunggu review' where id = est.id;
  return approval_id;
end;
$$;
revoke all on function public.request_estimate_review(uuid) from public;
grant execute on function public.request_estimate_review(uuid) to authenticated;
