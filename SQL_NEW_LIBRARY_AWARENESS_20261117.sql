-- Nongchik Library: additive repair for the two new content tables.
-- Review before running. Does not delete or rewrite existing content records.
-- Admin detection intentionally matches Flutter: public.profiles.role = 'admin'.
CREATE TABLE IF NOT EXISTS public.public_library_items (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), title text NOT NULL, category text NOT NULL DEFAULT '',
 description text NOT NULL DEFAULT '', subdistrict text NOT NULL DEFAULT '',
 photo_drive_ids text[] NOT NULL DEFAULT '{}', document_drive_ids text[] NOT NULL DEFAULT '{}',
 created_by uuid NOT NULL REFERENCES auth.users(id),
 status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved')),
 is_public boolean NOT NULL DEFAULT false,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.awareness_media_items (LIKE public.public_library_items INCLUDING ALL);

-- Details is intentionally TEXT because the application stores a JSON-encoded
-- form object there; this also repairs databases where the column was added as TEXT.
ALTER TABLE public.public_library_items ADD COLUMN IF NOT EXISTS details text NOT NULL DEFAULT '';
ALTER TABLE public.awareness_media_items ADD COLUMN IF NOT EXISTS details text NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS public_library_items_status_created_idx ON public.public_library_items(status, created_at DESC);
CREATE INDEX IF NOT EXISTS awareness_media_items_status_created_idx ON public.awareness_media_items(status, created_at DESC);
-- LIKE INCLUDING ALL copies constraints/defaults/indexes; both tables are independent.

DO $$ DECLARE t text; BEGIN
 FOR t IN SELECT unnest(ARRAY['public_library_items','awareness_media_items']) LOOP
  EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
  EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t||'_read', t);
  EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT USING ((is_public AND status = ''approved'') OR (auth.role() = ''authenticated'' AND (EXISTS (SELECT 1 FROM public.profiles ap WHERE ap.id = auth.uid() AND ap.role = ''admin'') OR created_by = auth.uid())))', t||'_read', t);
  EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t||'_insert', t);
  EXECUTE format('CREATE POLICY %I ON public.%I FOR INSERT TO authenticated WITH CHECK (created_by = auth.uid() AND status = ''pending'' AND is_public = false AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true AND (p.role = ''admin'' OR p.subdistrict = subdistrict)))', t||'_insert', t);
  EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t||'_update', t);
  EXECUTE format('CREATE POLICY %I ON public.%I FOR UPDATE TO authenticated USING (EXISTS (SELECT 1 FROM public.profiles ap WHERE ap.id = auth.uid() AND ap.role = ''admin'') OR (created_by = auth.uid() AND status = ''pending'')) WITH CHECK (EXISTS (SELECT 1 FROM public.profiles ap WHERE ap.id = auth.uid() AND ap.role = ''admin'') OR (created_by = auth.uid() AND status = ''pending'' AND is_public = false AND subdistrict = (SELECT p.subdistrict FROM public.profiles p WHERE p.id = auth.uid() AND p.is_active = true)))', t||'_update', t);
  EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t||'_delete', t);
  EXECUTE format('CREATE POLICY %I ON public.%I FOR DELETE TO authenticated USING (EXISTS (SELECT 1 FROM public.profiles ap WHERE ap.id = auth.uid() AND ap.role = ''admin''))', t||'_delete', t);
  EXECUTE format('GRANT SELECT ON public.%I TO anon, authenticated', t);
  EXECUTE format('GRANT INSERT, UPDATE, DELETE ON public.%I TO authenticated', t);
 END LOOP;
END $$;

-- Public portal uses public_<table> views with id and JSON data.
-- SECURITY INVOKER ensures underlying RLS is evaluated for the actual viewer.
CREATE OR REPLACE VIEW public.public_public_library_items WITH (security_invoker = true) AS
 SELECT id, to_jsonb(t) AS data FROM public.public_library_items t WHERE is_public = true AND status = 'approved';
CREATE OR REPLACE VIEW public.public_awareness_media_items WITH (security_invoker = true) AS
 SELECT id, to_jsonb(t) AS data FROM public.awareness_media_items t WHERE is_public = true AND status = 'approved';
GRANT SELECT ON public.public_public_library_items, public.public_awareness_media_items TO anon, authenticated;

-- Extend the existing report category CHECK without touching existing report records.
ALTER TABLE public.activity_reports DROP CONSTRAINT IF EXISTS activity_reports_linked_menu_check;
ALTER TABLE public.activity_reports ADD CONSTRAINT activity_reports_linked_menu_check CHECK (linked_menu IN (
 'learning_resources','local_wisdom','local_scholars','community_book_houses',
 'subdistrict_learning_centers','tourist_attractions','traditional_foods',
 'village_book_corners','public_library_items','awareness_media_items'
));
NOTIFY pgrst, 'reload schema';
