-- Opt-in seed data for an empty workspace, scoped to the authenticated workspace owner/admin.
create or replace function public.seed_demo_workspace(target_org uuid)
returns jsonb language plpgsql security definer set search_path = public
as $$
declare
  client_logistics uuid;
  client_office uuid;
  project_warehouse uuid;
  project_office uuid;
  project_retail uuid;
  estimate_pending uuid;
  estimate_draft uuid;
begin
  if auth.uid() is null then raise exception 'Authentication required'; end if;
  if not public.is_org_admin(target_org) then raise exception 'Only workspace owners/admins can add sample data'; end if;
  if exists (select 1 from public.projects where organization_id = target_org)
     or exists (select 1 from public.leads where organization_id = target_org)
     or exists (select 1 from public.estimates where organization_id = target_org)
     or exists (select 1 from public.cameras where organization_id = target_org)
     or exists (select 1 from public.floor_plans where organization_id = target_org) then
    raise exception 'Sample data can only be added to an empty workspace';
  end if;

  insert into public.clients(organization_id,name,email,phone,address)
  values (target_org,'PT Contoh Logistik','demo-logistik@example.invalid','021-555-0140','Kawasan Industri Cikarang')
  returning id into client_logistics;
  insert into public.clients(organization_id,name,email,phone,address)
  values (target_org,'CV Contoh Teknologi','demo-kantor@example.invalid','031-555-0172','Surabaya, Jawa Timur')
  returning id into client_office;

  insert into public.projects(organization_id,client_id,title,location,phase,status,progress,target_date,created_by)
  values (target_org,client_logistics,'Gudang Demo — CCTV & Access Control','Cikarang','Desain','Berjalan',62,current_date+21,auth.uid())
  returning id into project_warehouse;
  insert into public.projects(organization_id,client_id,title,location,phase,status,progress,target_date,created_by)
  values (target_org,client_office,'Kantor Demo — Upgrade CCTV','Surabaya','Survey','Berjalan',28,current_date+35,auth.uid())
  returning id into project_office;
  insert into public.projects(organization_id,client_id,title,location,phase,status,progress,target_date,created_by)
  values (target_org,client_logistics,'Ruko Demo — CCTV IP 16 Kanal','Mojokerto','RAB','Review',45,current_date+14,auth.uid())
  returning id into project_retail;

  insert into public.cameras(organization_id,project_id,name,model,resolution_mpx,bitrate_mbps,horizontal_fov,heading_deg,scene_width_m,retention_days,zone,x_percent,y_percent)
  values
    (target_org,project_warehouse,'CAM-01','Dome IP 4MP',4,4,102,0,12,30,'Area loading',18,26),
    (target_org,project_warehouse,'CAM-02','Bullet IP 4MP',4,5,88,90,10,30,'Gerbang utama',78,24),
    (target_org,project_warehouse,'CAM-03','Turret IP 4MP',4,4,110,180,14,30,'Area rak A',42,65),
    (target_org,project_warehouse,'CAM-04','Bullet IP 8MP',8,8,72,270,9,45,'Area parkir',83,76),
    (target_org,project_office,'CAM-01','Dome IP 4MP',4,4,102,45,11,30,'Lobby',25,32),
    (target_org,project_office,'CAM-02','Dome IP 4MP',4,4,102,225,11,30,'Koridor',69,62);

  insert into public.leads(organization_id,company,contact_name,email,phone,source,stage,estimated_value,follow_up_date,created_by)
  values
    (target_org,'PT Bumi Konstruksi','Rina Puspita','rina@example.invalid','0812-0000-0101','Referensi','Kualifikasi',185000000,current_date+3,auth.uid()),
    (target_org,'Hotel Puncak Raya','Budi Santoso','budi@example.invalid','0812-0000-0102','Website','Proposal',320000000,current_date+5,auth.uid()),
    (target_org,'Kampus Merdeka','Sari Wulandari','sari@example.invalid','0812-0000-0103','Pameran','Baru',95000000,current_date+7,auth.uid());

  insert into public.estimates(organization_id,project_id,title,items,subtotal,tax_rate,created_by)
  values (target_org,project_warehouse,'RAB Demo — Gudang Cikarang',
    '[{"description":"Kamera IP 4MP","quantity":20,"unit_price":1850000},{"description":"NVR 32 kanal","quantity":1,"unit_price":12800000},{"description":"Instalasi dan konfigurasi","quantity":1,"unit_price":16500000}]'::jsonb,
    66300000,11,auth.uid()) returning id into estimate_pending;
  insert into public.estimates(organization_id,project_id,title,items,subtotal,tax_rate,created_by)
  values (target_org,project_office,'RAB Demo — Kantor Surabaya',
    '[{"description":"Kamera dome 4MP","quantity":12,"unit_price":1625000},{"description":"NVR 16 kanal","quantity":1,"unit_price":8500000}]'::jsonb,
    28000000,11,auth.uid()) returning id into estimate_draft;

  perform public.request_estimate_review(estimate_pending);

  insert into public.activity_log(organization_id,actor_id,action,entity_type,entity_id,details)
  values
    (target_org,auth.uid(),'demo_seeded','workspace',target_org,jsonb_build_object('projects',3,'cameras',6,'leads',3,'estimates',2));

  return jsonb_build_object('clients',2,'projects',3,'cameras',6,'leads',3,'estimates',2,'pending_approvals',1);
end;
$$;
revoke all on function public.seed_demo_workspace(uuid) from public;
grant execute on function public.seed_demo_workspace(uuid) to authenticated;
