-- ระบบรายงานผลกิจกรรม ห้องสมุดประชาชนอำเภอหนองจิก
-- รันสคริปต์นี้ใน Supabase SQL Editor ก่อนเปิดใช้งานเมนู
CREATE TABLE IF NOT EXISTS public.activity_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  activity_date date NOT NULL,
  activity_type text NOT NULL DEFAULT 'ส่งเสริมการอ่าน',
  subdistrict text NOT NULL DEFAULT '',
  venue text NOT NULL DEFAULT '',
  target_group text NOT NULL DEFAULT '',
  participants_count integer NOT NULL DEFAULT 0 CHECK (participants_count >= 0),
  objectives text NOT NULL DEFAULT '',
  activity_details text NOT NULL DEFAULT '',
  outcomes text NOT NULL DEFAULT '',
  problems text NOT NULL DEFAULT '',
  suggestions text NOT NULL DEFAULT '',
  photo_drive_ids text[] NOT NULL DEFAULT '{}',
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.activity_reports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS activity_reports_select ON public.activity_reports;
CREATE POLICY activity_reports_select ON public.activity_reports
FOR SELECT TO authenticated
USING (
  created_by = auth.uid()
  OR public.is_admin()
);
DROP POLICY IF EXISTS activity_reports_insert ON public.activity_reports;
CREATE POLICY activity_reports_insert ON public.activity_reports
FOR INSERT TO authenticated
WITH CHECK (
  created_by = auth.uid()
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true)
  AND (
    public.is_admin()
    OR subdistrict = COALESCE((SELECT p.subdistrict FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true), '')
  )
);
DROP POLICY IF EXISTS activity_reports_update ON public.activity_reports;
CREATE POLICY activity_reports_update ON public.activity_reports
FOR UPDATE TO authenticated
USING (created_by = auth.uid() OR public.is_admin())
WITH CHECK (
  public.is_admin()
  OR (
    created_by = auth.uid()
    AND subdistrict = COALESCE((SELECT p.subdistrict FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true), '')
  )
);
DROP POLICY IF EXISTS activity_reports_delete ON public.activity_reports;
CREATE POLICY activity_reports_delete ON public.activity_reports
FOR DELETE TO authenticated
USING (public.is_admin() OR created_by = auth.uid());

CREATE OR REPLACE FUNCTION public.activity_reports_set_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS activity_reports_updated_at ON public.activity_reports;
CREATE TRIGGER activity_reports_updated_at
BEFORE UPDATE ON public.activity_reports
FOR EACH ROW EXECUTE FUNCTION public.activity_reports_set_updated_at();

CREATE INDEX IF NOT EXISTS activity_reports_activity_date_idx ON public.activity_reports(activity_date DESC);
CREATE INDEX IF NOT EXISTS activity_reports_subdistrict_idx ON public.activity_reports(subdistrict);
NOTIFY pgrst, 'reload schema';

-- เพิ่มรายละเอียดจำนวนผู้เข้าร่วมแยกเพศและช่วงอายุ (รองรับตารางเดิม)
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS male_count integer NOT NULL DEFAULT 0 CHECK (male_count >= 0),
  ADD COLUMN IF NOT EXISTS female_count integer NOT NULL DEFAULT 0 CHECK (female_count >= 0),
  ADD COLUMN IF NOT EXISTS age_min integer CHECK (age_min IS NULL OR (age_min >= 0 AND age_min <= 120)),
  ADD COLUMN IF NOT EXISTS age_max integer CHECK (age_max IS NULL OR (age_max >= 0 AND age_max <= 120));

-- คงยอดรวมเดิมให้สอดคล้องกับจำนวนชายและหญิงในข้อมูลที่บันทึกใหม่
NOTIFY pgrst, 'reload schema';


-- เชื่อมโยงรายงานผลกิจกรรมกับเมนูหลักทั้ง 8 เมนู
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS linked_menu text NOT NULL DEFAULT 'learning_resources',
  ADD COLUMN IF NOT EXISTS related_item_name text NOT NULL DEFAULT '';

ALTER TABLE public.activity_reports
  DROP CONSTRAINT IF EXISTS activity_reports_linked_menu_check;
ALTER TABLE public.activity_reports
  ADD CONSTRAINT activity_reports_linked_menu_check CHECK (linked_menu IN (
    'learning_resources',
    'local_wisdom',
    'local_scholars',
    'community_book_houses',
    'subdistrict_learning_centers',
    'tourist_attractions',
    'traditional_foods',
    'village_book_corners'
  ));

CREATE INDEX IF NOT EXISTS activity_reports_linked_menu_idx
  ON public.activity_reports(linked_menu);
NOTIFY pgrst, 'reload schema';
