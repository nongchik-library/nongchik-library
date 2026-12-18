-- เพิ่มข้อมูลไตรมาสสำหรับรายงานผลกิจกรรม
-- รันใน Supabase SQL Editor ก่อน Deploy โค้ดเวอร์ชันนี้
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS quarter text NOT NULL DEFAULT '';

ALTER TABLE public.activity_reports
  DROP CONSTRAINT IF EXISTS activity_reports_quarter_check;

ALTER TABLE public.activity_reports
  ADD CONSTRAINT activity_reports_quarter_check
  CHECK (quarter IN ('', 'ไตรมาส 1', 'ไตรมาส 2', 'ไตรมาส 3', 'ไตรมาส 4'));

NOTIFY pgrst, 'reload schema';
