-- เพิ่มช่องเก็บลิงก์ YouTube หลายรายการ โดยไม่กระทบข้อมูลเดิม
-- รันใน Supabase SQL Editor ก่อนนำแอปเวอร์ชันนี้ไปใช้งาน
ALTER TABLE public.learning_resources ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.local_wisdom ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.local_scholars ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.community_book_houses ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.subdistrict_learning_centers ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.tourist_attractions ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.traditional_foods ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.village_book_corners ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE public.community_career_projects ADD COLUMN IF NOT EXISTS youtube_links jsonb NOT NULL DEFAULT '[]'::jsonb;

-- ตรวจสอบว่าคอลัมน์ถูกเพิ่มครบทุกตาราง
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND column_name = 'youtube_links'
  AND table_name IN (
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','tourist_attractions','traditional_foods',
    'village_book_corners','community_career_projects'
  )
ORDER BY table_name;
