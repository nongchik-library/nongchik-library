-- สร้างตัวนับจำนวนครั้งที่เข้าชมหน้า Public Portal
-- รันคำสั่งนี้ใน Supabase > SQL Editor เพียงครั้งเดียว

create table if not exists public.public_portal_stats (
  id smallint primary key check (id = 1),
  total_visits bigint not null default 0,
  updated_at timestamptz not null default now()
);

insert into public.public_portal_stats (id, total_visits)
values (1, 0)
on conflict (id) do nothing;

alter table public.public_portal_stats enable row level security;
revoke all on public.public_portal_stats from anon, authenticated;

create or replace function public.record_public_portal_visit()
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  current_total bigint;
begin
  insert into public.public_portal_stats (id, total_visits, updated_at)
  values (1, 1, now())
  on conflict (id) do update
    set total_visits = public.public_portal_stats.total_visits + 1,
        updated_at = now()
  returning total_visits into current_total;

  return current_total;
end;
$$;

revoke all on function public.record_public_portal_visit() from public;
grant execute on function public.record_public_portal_visit() to anon, authenticated;

notify pgrst, 'reload schema';
