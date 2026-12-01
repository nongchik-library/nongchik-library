-- Mobile Market Library: photos, GPS and Admin approval workflow
-- Safe to run after the initial SQL_MOBILE_MARKET_LIBRARY.sql migration.

alter table public.mobile_market_libraries
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists photo_drive_ids jsonb not null default '[]'::jsonb,
  add column if not exists status text not null default 'pending',
  add column if not exists approved_by uuid references auth.users(id) on delete set null,
  add column if not exists approved_at timestamptz;

update public.mobile_market_libraries set status = 'pending' where status is null;
alter table public.mobile_market_libraries
  drop constraint if exists mobile_market_libraries_status_check;
alter table public.mobile_market_libraries
  add constraint mobile_market_libraries_status_check
  check (status in ('pending','approved','rejected'));

create or replace function public.guard_mobile_market_library_approval()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare v_role text;
begin
  select role into v_role from public.profiles
    where id = auth.uid() and is_active is distinct from false;
  if v_role is distinct from 'admin' then
    new.status := 'pending';
    new.approved_by := null;
    new.approved_at := null;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_mobile_market_library_approval on public.mobile_market_libraries;
create trigger trg_guard_mobile_market_library_approval
before insert or update on public.mobile_market_libraries
for each row execute function public.guard_mobile_market_library_approval();

create or replace function public.review_mobile_market_library(p_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_status not in ('approved','rejected') then
    raise exception 'สถานะไม่ถูกต้อง';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and is_active is distinct from false
  ) then
    raise exception 'เฉพาะ Admin เท่านั้นที่อนุมัติหรือไม่อนุมัติข้อมูลได้';
  end if;
  update public.mobile_market_libraries
  set status = p_status,
      approved_by = case when p_status = 'approved' then auth.uid() else null end,
      approved_at = case when p_status = 'approved' then now() else null end,
      updated_at = now()
  where id = p_id;
  if not found then raise exception 'ไม่พบข้อมูลตลาด'; end if;
end;
$$;

revoke all on function public.review_mobile_market_library(uuid,text) from public;
grant execute on function public.review_mobile_market_library(uuid,text) to authenticated;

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
    'youtube_url', youtube_url, 'latitude', latitude, 'longitude', longitude,
    'photo_drive_ids', photo_drive_ids, 'created_at', created_at, 'approved_at', approved_at
  ) as data
from public.mobile_market_libraries
where status = 'approved';

grant select on public.public_mobile_market_libraries to anon, authenticated;
