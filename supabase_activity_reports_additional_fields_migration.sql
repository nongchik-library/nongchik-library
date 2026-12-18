-- Migration: เพิ่มข้อมูลประกอบรายงานผลกิจกรรม
-- รันใน Supabase SQL Editor เพียงครั้งเดียว ก่อน Deploy โค้ดเวอร์ชันนี้
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS service_count integer NOT NULL DEFAULT 0
    CHECK (service_count >= 0),
  ADD COLUMN IF NOT EXISTS satisfaction_percent numeric(5,2)
    CHECK (satisfaction_percent IS NULL OR (satisfaction_percent >= 0 AND satisfaction_percent <= 100)),
  ADD COLUMN IF NOT EXISTS benefits_received text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS benefits_other text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS reporter_name text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS reporter_phone text NOT NULL DEFAULT '';

NOTIFY pgrst, 'reload schema';
