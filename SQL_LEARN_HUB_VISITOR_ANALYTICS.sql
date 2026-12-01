-- Nongchik Learn Hub: anonymous visitor analytics
-- Run once in Supabase SQL Editor. No names, emails, phone numbers or account IDs are stored.

create table if not exists public.learn_hub_visit_events (
  id bigint generated always as identity primary key,
  topic_key text not null,
  topic_title text not null,
  item_id text,
  item_title text,
  visitor_id text not null,
  visited_at timestamptz not null default now(),
  constraint learn_hub_visit_events_topic_check check (topic_key in (
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','public_library_items','mobile_market_libraries','awareness_media_items'
  )),
  constraint learn_hub_visit_events_visitor_length check (char_length(visitor_id) between 12 and 160),
  constraint learn_hub_visit_events_title_length check (char_length(topic_title) between 1 and 120)
);

create index if not exists learn_hub_visit_events_visited_at_idx on public.learn_hub_visit_events (visited_at desc);
create index if not exists learn_hub_visit_events_topic_time_idx on public.learn_hub_visit_events (topic_key, visited_at desc);
create index if not exists learn_hub_visit_events_item_idx on public.learn_hub_visit_events (topic_key, item_id, visited_at desc);

alter table public.learn_hub_visit_events enable row level security;
revoke all on public.learn_hub_visit_events from anon, authenticated;
grant select on public.learn_hub_visit_events to authenticated;

drop policy if exists "Admins can read Learn Hub visit analytics" on public.learn_hub_visit_events;
create policy "Admins can read Learn Hub visit analytics"
on public.learn_hub_visit_events for select to authenticated
using (exists (
  select 1 from public.profiles p
  where p.id = auth.uid() and p.role = 'admin'
));

create or replace function public.record_learn_hub_visit(
  p_topic_key text,
  p_topic_title text,
  p_item_id text default null,
  p_item_title text default null,
  p_visitor_id text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_topic_key not in (
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','public_library_items','mobile_market_libraries','awareness_media_items'
  ) then
    raise exception 'Invalid topic';
  end if;
  if p_visitor_id is null or char_length(p_visitor_id) < 12 or char_length(p_visitor_id) > 160 then
    raise exception 'Invalid anonymous visitor token';
  end if;
  if p_topic_title is null or char_length(p_topic_title) < 1 or char_length(p_topic_title) > 120 then
    raise exception 'Invalid topic title';
  end if;
  insert into public.learn_hub_visit_events(topic_key, topic_title, item_id, item_title, visitor_id)
  values (p_topic_key, p_topic_title, nullif(left(coalesce(p_item_id,''),160),''), nullif(left(coalesce(p_item_title,''),240),''), p_visitor_id);
end;
$$;

revoke all on function public.record_learn_hub_visit(text,text,text,text,text) from public;
grant execute on function public.record_learn_hub_visit(text,text,text,text,text) to anon, authenticated;

notify pgrst, 'reload schema';
