-- V138: เพิ่มเมนู "มุมหนังสือหมู่บ้าน" และข้อมูลสำหรับ Dashboard
-- ปลอดภัยต่อข้อมูลเดิม: ไม่แก้ไข/ลบข้อมูล 7 เมนูเดิม

CREATE TABLE IF NOT EXISTS public.village_book_corners (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text DEFAULT '',
  subdistrict text DEFAULT '',
  address text DEFAULT '',
  contact text DEFAULT '',
  extra_info text DEFAULT '',
  latitude double precision,
  longitude double precision,
  photo_paths text[] NOT NULL DEFAULT '{}',
  certificate_paths text[] NOT NULL DEFAULT '{}',
  photo_drive_ids text[] NOT NULL DEFAULT '{}',
  certificate_drive_ids text[] NOT NULL DEFAULT '{}',
  person_photo_drive_id text,
  first_name text,
  last_name text,
  position text,
  contact_phone text,
  contact_line text,
  contact_facebook text,
  contact_tiktok text,
  gender text,
  birth_date text,
  education_level text,
  current_occupation text,
  responsible_teacher text,
  learning_process text,
  background_history text NOT NULL DEFAULT '',
  resource_history text NOT NULL DEFAULT '',
  awards text NOT NULL DEFAULT '',
  building_use text,
  permission_case text,
  independence text,
  weekday_hours text,
  weekend_hours text,
  opening_days text,
  learner_capacity text,
  parking_capacity text,
  internet text,
  water_supply text,
  electricity text,
  toilet text,
  notebook text,
  desktop text,
  tv text,
  tablet text,
  projector text,
  tables text,
  chairs text,
  created_by uuid NOT NULL REFERENCES auth.users(id),
  status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
  rejection_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- เผื่อฐานข้อมูลเดิมของ V137 ยังไม่มี 2 ช่องนี้: เพิ่มแบบไม่กระทบข้อมูลเดิม
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','tourist_attractions','traditional_foods'
  ] LOOP
    EXECUTE format('ALTER TABLE public.%I ADD COLUMN IF NOT EXISTS learner_capacity text', t);
    EXECUTE format('ALTER TABLE public.%I ADD COLUMN IF NOT EXISTS parking_capacity text', t);
  END LOOP;
END $$;

ALTER TABLE public.village_book_corners ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "read approved own admin" ON public.village_book_corners;
CREATE POLICY "read approved own admin" ON public.village_book_corners
FOR SELECT TO authenticated
USING (
  (status = 'approved' AND EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid() AND p.is_active = true
  ))
  OR created_by = auth.uid()
  OR public.is_admin()
);

DROP POLICY IF EXISTS "insert own assigned subdistrict" ON public.village_book_corners;
CREATE POLICY "insert own assigned subdistrict" ON public.village_book_corners
FOR INSERT TO authenticated
WITH CHECK (
  created_by = auth.uid()
  AND EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid() AND p.is_active = true
  )
  AND (
    public.is_admin()
    OR subdistrict = COALESCE((
      SELECT p.subdistrict FROM public.profiles p
      WHERE p.id = auth.uid() AND p.is_active = true
    ), '')
  )
);

DROP POLICY IF EXISTS "update own assigned subdistrict" ON public.village_book_corners;
CREATE POLICY "update own assigned subdistrict" ON public.village_book_corners
FOR UPDATE TO authenticated
USING (created_by = auth.uid() OR public.is_admin())
WITH CHECK (
  public.is_admin()
  OR (
    created_by = auth.uid()
    AND subdistrict = COALESCE((
      SELECT p.subdistrict FROM public.profiles p
      WHERE p.id = auth.uid() AND p.is_active = true
    ), '')
  )
);

DROP POLICY IF EXISTS "delete admin" ON public.village_book_corners;
CREATE POLICY "delete admin" ON public.village_book_corners
FOR DELETE TO authenticated
USING (public.is_admin());

DROP TRIGGER IF EXISTS set_updated_at ON public.village_book_corners;
CREATE TRIGGER set_updated_at
BEFORE UPDATE ON public.village_book_corners
FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS protect_content_fields ON public.village_book_corners;
CREATE TRIGGER protect_content_fields
BEFORE UPDATE ON public.village_book_corners
FOR EACH ROW EXECUTE FUNCTION public.protect_content_fields();

NOTIFY pgrst, 'reload schema';
