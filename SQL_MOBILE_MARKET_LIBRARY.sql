-- ห้องสมุดเคลื่อนที่สำหรับชาวตลาด : Nongchik Learn Hub
-- Run once in Supabase SQL Editor for the project's existing database.

create table if not exists public.mobile_market_libraries (
  id uuid primary key default gen_random_uuid(),
  market_name text not null,
  address text,
  house_no text,
  village_no text,
  subdistrict text,
  district text,
  province text,
  responsible_first_name text,
  responsible_last_name text,
  responsible_position text,
  owner_first_name text,
  owner_last_name text,
  owner_phone text,
  owner_line_id text,
  owner_facebook text,
  owner_tiktok text,
  youtube_url text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.mobile_market_libraries enable row level security;

drop policy if exists "market_library_authenticated_read" on public.mobile_market_libraries;
drop policy if exists "market_library_authenticated_insert" on public.mobile_market_libraries;
drop policy if exists "market_library_authenticated_update" on public.mobile_market_libraries;
drop policy if exists "market_library_authenticated_delete" on public.mobile_market_libraries;

create policy "market_library_authenticated_read" on public.mobile_market_libraries
  for select to authenticated using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','teacher') and p.is_active is distinct from false));
create policy "market_library_authenticated_insert" on public.mobile_market_libraries
  for insert to authenticated with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','teacher') and p.is_active is distinct from false));
create policy "market_library_authenticated_update" on public.mobile_market_libraries
  for update to authenticated using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','teacher') and p.is_active is distinct from false)) with check (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role in ('admin','teacher') and p.is_active is distinct from false));
create policy "market_library_authenticated_delete" on public.mobile_market_libraries
  for delete to authenticated using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false));

-- Public portal reads only this projection; no direct anonymous table access is granted.
create or replace view public.public_mobile_market_libraries
with (security_barrier = true)
as
select id,
  jsonb_build_object(
    'id', id, 'market_name', market_name, 'address', address, 'house_no', house_no,
    'village_no', village_no, 'subdistrict', subdistrict, 'district', district,
    'province', province, 'responsible_first_name', responsible_first_name,
    'responsible_last_name', responsible_last_name, 'responsible_position', responsible_position,
    'owner_first_name', owner_first_name, 'owner_last_name', owner_last_name,
    'owner_phone', owner_phone, 'owner_line_id', owner_line_id,
    'owner_facebook', owner_facebook, 'owner_tiktok', owner_tiktok,
    'youtube_url', youtube_url, 'created_at', created_at
  ) as data
from public.mobile_market_libraries;

grant select on public.public_mobile_market_libraries to anon, authenticated;
grant select, insert, update, delete on public.mobile_market_libraries to authenticated;
