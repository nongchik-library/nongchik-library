-- E-book analytics diagnostic (read-only checks plus one explicit test event)
-- 1) Find an approved E-book ID:
select id, title, status, source_type
from public.ebooks
where status = 'approved'
order by created_at desc
limit 10;

-- 2) After copying one approved id from the result, replace <APPROVED_EBOOK_UUID>
--    below and run this test insert through the RPC:
-- select public.record_ebook_event(
--   '<APPROVED_EBOOK_UUID>'::uuid,
--   'external_click',
--   'manual-sql-test-visitor-20261201'
-- );
--
-- 3) Verify:
-- select id, ebook_id, event_type, visitor_id, created_at
-- from public.ebook_events
-- order by created_at desc
-- limit 20;
