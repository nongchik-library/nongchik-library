-- Nongchik Learning Hub: เพิ่มข้อมูลการนำความรู้ไปใช้ในโครงการพัฒนาอาชีพชุมชน
-- ปลอดภัยต่อข้อมูลเดิม: เพิ่มเฉพาะคอลัมน์ JSONB ใหม่ ไม่แก้ไขหรือลบแถวเดิม
-- ให้รันใน Supabase SQL Editor เพียงครั้งเดียวก่อนใช้แบบฟอร์มเวอร์ชันใหม่

ALTER TABLE public.community_career_projects
  ADD COLUMN IF NOT EXISTS knowledge_application jsonb
  NOT NULL DEFAULT '{"items":[],"total":0}'::jsonb;

COMMENT ON COLUMN public.community_career_projects.knowledge_application IS
  'ข้อมูลการนำความรู้ไปใช้ แยกชาย หญิง และรวมรายด้าน พร้อมยอดรวมทั้งหมด';

NOTIFY pgrst, 'reload schema';
