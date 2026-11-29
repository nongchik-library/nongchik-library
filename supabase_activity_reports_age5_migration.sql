-- เพิ่มการบันทึกจำนวนผู้เข้าร่วมรายงานผลกิจกรรม แยกเป็น 5 ช่วงอายุ
-- รองรับตาราง activity_reports ที่มีอยู่แล้ว โดยไม่ลบคอลัมน์ age_min / age_max เดิม
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS age_under_15 integer NOT NULL DEFAULT 0 CHECK (age_under_15 >= 0),
  ADD COLUMN IF NOT EXISTS age_15_25 integer NOT NULL DEFAULT 0 CHECK (age_15_25 >= 0),
  ADD COLUMN IF NOT EXISTS age_26_40 integer NOT NULL DEFAULT 0 CHECK (age_26_40 >= 0),
  ADD COLUMN IF NOT EXISTS age_41_59 integer NOT NULL DEFAULT 0 CHECK (age_41_59 >= 0),
  ADD COLUMN IF NOT EXISTS age_60_plus integer NOT NULL DEFAULT 0 CHECK (age_60_plus >= 0);

NOTIFY pgrst, 'reload schema';
