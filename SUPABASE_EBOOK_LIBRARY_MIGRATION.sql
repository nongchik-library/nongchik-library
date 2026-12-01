-- Nongchik Learn Hub: E-book Library
-- Run this migration once in Supabase SQL Editor.
-- Keeps uploaded PDF/cover files in the existing Google Drive Edge Function flow.

create table if not exists public.ebooks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(trim(title)) between 1 and 240),
  author text not null default '',
  category text not null default 'ทั่วไป',
  description text not null default '',
  source_type text not null check (source_type in ('upload','link')),
  pdf_drive_id text,
  cover_drive_id text,
  external_url text,
  status text not null default 'pending' check (status in ('draft','pending','approved','rejected','hidden')),
  created_by uuid not null references auth.users(id) on delete restrict,
  approved_by uuid references auth.users(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint ebooks_source_payload_check check (
    (source_type = 'upload' and pdf_drive_id is not null and nullif(trim(pdf_drive_id),'') is not null and external_url is null)
    or
    (source_type = 'link' and external_url is not null and external_url ~* '^https?://' and pdf_drive_id is null)
  )
);

create index if not exists ebooks_status_created_idx on public.ebooks(status, created_at desc);
create index if not exists ebooks_created_by_idx on public.ebooks(created_by, created_at desc);
create index if not exists ebooks_category_idx on public.ebooks(category);

alter table public.ebooks enable row level security;
revoke all on public.ebooks from anon, authenticated;
grant select on public.ebooks to authenticated;
grant select (id, title, author, category, description, source_type, pdf_drive_id, cover_drive_id, external_url, created_at, approved_at) on public.ebooks to anon;
grant insert, update, delete on public.ebooks to authenticated;

-- Public-facing view omits creator and reviewer account identifiers.
create or replace view public.public_ebooks
with (security_invoker = true)
as
select id, title, author, category, description, source_type, pdf_drive_id, cover_drive_id, external_url, created_at, approved_at
from public.ebooks
where status = 'approved';
grant select on public.public_ebooks to anon, authenticated;

drop policy if exists "Public can read approved ebooks" on public.ebooks;
create policy "Public can read approved ebooks" on public.ebooks
for select to anon, authenticated using (status = 'approved');

drop policy if exists "Owners and admins can read manageable ebooks" on public.ebooks;
create policy "Owners and admins can read manageable ebooks" on public.ebooks
for select to authenticated using (
  created_by = auth.uid() or exists (
    select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false
  )
);

drop policy if exists "Authenticated users can submit ebooks" on public.ebooks;
create policy "Authenticated users can submit ebooks" on public.ebooks
for insert to authenticated with check (
  created_by = auth.uid() and status in ('draft','pending') and approved_by is null and approved_at is null
);

drop policy if exists "Owners can edit pending ebooks and admins can edit all" on public.ebooks;
create policy "Owners can edit pending ebooks and admins can edit all" on public.ebooks
for update to authenticated using (
  (created_by = auth.uid() and status in ('draft','pending')) or
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false)
) with check (
  (created_by = auth.uid() and status in ('draft','pending') and approved_by is null and approved_at is null) or
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false)
);

drop policy if exists "Admins can delete ebooks" on public.ebooks;
create policy "Admins can delete ebooks" on public.ebooks
for delete to authenticated using (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false)
);

create table if not exists public.ebook_events (
  id bigint generated always as identity primary key,
  ebook_id uuid not null references public.ebooks(id) on delete cascade,
  event_type text not null check (event_type in ('view','download','external_click')),
  visitor_id text not null check (char_length(visitor_id) between 12 and 160),
  created_at timestamptz not null default now()
);
create index if not exists ebook_events_ebook_time_idx on public.ebook_events(ebook_id, created_at desc);
create index if not exists ebook_events_type_time_idx on public.ebook_events(event_type, created_at desc);

alter table public.ebook_events enable row level security;
revoke all on public.ebook_events from anon, authenticated;
grant select on public.ebook_events to authenticated;
drop policy if exists "Admins can read ebook statistics" on public.ebook_events;
create policy "Admins can read ebook statistics" on public.ebook_events
for select to authenticated using (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin' and p.is_active is distinct from false)
);

create or replace function public.record_ebook_event(
  p_ebook_id uuid,
  p_event_type text,
  p_visitor_id text
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_event_type not in ('view','download','external_click') then
    raise exception 'Invalid E-book event type';
  end if;
  if p_visitor_id is null or char_length(p_visitor_id) < 12 or char_length(p_visitor_id) > 160 then
    raise exception 'Invalid anonymous visitor token';
  end if;
  if not exists (select 1 from public.ebooks e where e.id = p_ebook_id and e.status = 'approved') then
    raise exception 'E-book is not publicly available';
  end if;
  insert into public.ebook_events(ebook_id, event_type, visitor_id)
  values (p_ebook_id, p_event_type, p_visitor_id);
end;
$$;
revoke all on function public.record_ebook_event(uuid,text,text) from public;
grant execute on function public.record_ebook_event(uuid,text,text) to anon, authenticated;

create or replace function public.set_ebooks_updated_at()
returns trigger language plpgsql set search_path = public as $$
begin new.updated_at = now(); return new; end; $$;
drop trigger if exists ebooks_updated_at_trigger on public.ebooks;
create trigger ebooks_updated_at_trigger before update on public.ebooks
for each row execute function public.set_ebooks_updated_at();

notify pgrst, 'reload schema';
