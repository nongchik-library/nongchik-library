-- ตารางข้อมูลเมนูโครงการพัฒนาอาชีพชุมชน
-- รันใน Supabase SQL Editor ก่อนเปิดใช้งานเมนู
CREATE TABLE IF NOT EXISTS public.community_career_projects (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  project_title text NOT NULL,
  course_name text NOT NULL DEFAULT '',
  activity_duration text NOT NULL DEFAULT '',
  target_group text NOT NULL DEFAULT '',
  male_count integer NOT NULL DEFAULT 0 CHECK (male_count >= 0),
  female_count integer NOT NULL DEFAULT 0 CHECK (female_count >= 0),
  participants_count integer NOT NULL DEFAULT 0 CHECK (participants_count >= 0),
  subdistrict text NOT NULL DEFAULT '',
  venue text NOT NULL DEFAULT '',
  details text NOT NULL DEFAULT '',
  objectives text NOT NULL DEFAULT '',
  outcomes text NOT NULL DEFAULT '',
  problems text NOT NULL DEFAULT '',
  suggestions text NOT NULL DEFAULT '',
  photo_drive_ids text[] NOT NULL DEFAULT '{}',
  created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.community_career_projects ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS community_career_projects_select ON public.community_career_projects;
CREATE POLICY community_career_projects_select ON public.community_career_projects
FOR SELECT TO authenticated USING (created_by = auth.uid() OR public.is_admin());
DROP POLICY IF EXISTS community_career_projects_insert ON public.community_career_projects;
CREATE POLICY community_career_projects_insert ON public.community_career_projects
FOR INSERT TO authenticated WITH CHECK (
  created_by = auth.uid()
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true)
  AND (public.is_admin() OR subdistrict = COALESCE((SELECT p.subdistrict FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true), ''))
);
DROP POLICY IF EXISTS community_career_projects_update ON public.community_career_projects;
CREATE POLICY community_career_projects_update ON public.community_career_projects
FOR UPDATE TO authenticated USING (created_by = auth.uid() OR public.is_admin())
WITH CHECK (public.is_admin() OR (created_by = auth.uid() AND subdistrict = COALESCE((SELECT p.subdistrict FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true), '')));
DROP POLICY IF EXISTS community_career_projects_delete ON public.community_career_projects;
CREATE POLICY community_career_projects_delete ON public.community_career_projects
FOR DELETE TO authenticated USING (public.is_admin() OR created_by = auth.uid());

CREATE OR REPLACE FUNCTION public.community_career_projects_set_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = now(); RETURN NEW; END;
$$;
DROP TRIGGER IF EXISTS community_career_projects_updated_at ON public.community_career_projects;
CREATE TRIGGER community_career_projects_updated_at BEFORE UPDATE ON public.community_career_projects
FOR EACH ROW EXECUTE FUNCTION public.community_career_projects_set_updated_at();
CREATE INDEX IF NOT EXISTS community_career_projects_created_at_idx ON public.community_career_projects(created_at DESC);
CREATE INDEX IF NOT EXISTS community_career_projects_subdistrict_idx ON public.community_career_projects(subdistrict);
NOTIFY pgrst, 'reload schema';
