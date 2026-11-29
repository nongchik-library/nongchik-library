-- ซ่อม Public Portal: สร้าง public views ให้มีคอลัมน์ data ตามที่ Flutter เรียกใช้
-- ใช้กับฐานข้อมูลเดิมของ Nongchik Library โดยไม่แก้ไขหรือลบข้อมูลต้นฉบับ
-- รันทั้งหมดใน Supabase > SQL Editor > Run

-- 1) ยืนยันว่าตารางต้นฉบับมี is_public
ALTER TABLE public.community_career_projects
  ADD COLUMN IF NOT EXISTS is_public boolean NOT NULL DEFAULT false;

ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS is_public boolean NOT NULL DEFAULT false;

-- 2) ลบเฉพาะ VIEW เดิม (ไม่แตะตารางต้นฉบับ) แล้วสร้างใหม่ให้มี id และ data
DROP VIEW IF EXISTS public.public_community_career_projects;
CREATE VIEW public.public_community_career_projects
WITH (security_barrier = true)
AS
SELECT
  x.id,
  to_jsonb(x) - ARRAY[
    'created_by', 'rejection_reason', 'contact_phone', 'contact_line',
    'contact_facebook', 'contact_tiktok', 'first_name', 'last_name',
    'birth_date', 'gender', 'education_level', 'person_photo_drive_id',
    'contact', 'phone', 'telephone', 'email', 'line_id', 'facebook',
    'citizen_id', 'national_id', 'address_detail'
  ]::text[] AS data
FROM public.community_career_projects AS x
WHERE x.is_public = true;

DROP VIEW IF EXISTS public.public_activity_reports;
CREATE VIEW public.public_activity_reports
WITH (security_barrier = true)
AS
SELECT
  x.id,
  to_jsonb(x) - ARRAY[
    'created_by', 'rejection_reason', 'contact_phone', 'contact_line',
    'contact_facebook', 'contact_tiktok', 'first_name', 'last_name',
    'birth_date', 'gender', 'education_level', 'person_photo_drive_id',
    'contact', 'phone', 'telephone', 'email', 'line_id', 'facebook',
    'citizen_id', 'national_id', 'address_detail'
  ]::text[] AS data
FROM public.activity_reports AS x
WHERE x.is_public = true;

-- 3) ให้ประชาชนอ่านได้เฉพาะ VIEW ที่กรอง is_public=true แล้ว
REVOKE ALL ON public.public_community_career_projects FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.public_activity_reports FROM PUBLIC, anon, authenticated;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT ON public.public_community_career_projects TO anon, authenticated;
GRANT SELECT ON public.public_activity_reports TO anon, authenticated;

NOTIFY pgrst, 'reload schema';

-- 4) ตรวจสอบผล: ควรเห็นคอลัมน์ id และ data และจำนวนรายการที่เผยแพร่
SELECT 'public_community_career_projects' AS view_name, count(*) AS published_rows
FROM public.public_community_career_projects
UNION ALL
SELECT 'public_activity_reports', count(*)
FROM public.public_activity_reports;
