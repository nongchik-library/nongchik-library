-- Nongchik Library: shared review feedback and audit history
-- Additive migration. Does not alter existing status constraints or delete existing data.

CREATE TABLE IF NOT EXISTS public.review_feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name text NOT NULL,
  record_id uuid NOT NULL,
  owner_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  admin_id uuid NOT NULL REFERENCES auth.users(id),
  message text NOT NULL CHECK (length(trim(message)) > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz,
  resolved_by uuid REFERENCES auth.users(id)
);
CREATE INDEX IF NOT EXISTS review_feedback_record_idx
  ON public.review_feedback(table_name, record_id, created_at DESC);
CREATE INDEX IF NOT EXISTS review_feedback_owner_idx
  ON public.review_feedback(owner_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.review_audit_history (
  id bigserial PRIMARY KEY,
  table_name text NOT NULL,
  record_id uuid NOT NULL,
  changed_by uuid REFERENCES auth.users(id),
  changed_at timestamptz NOT NULL DEFAULT now(),
  operation text NOT NULL,
  old_data jsonb,
  new_data jsonb
);
CREATE INDEX IF NOT EXISTS review_audit_record_idx
  ON public.review_audit_history(table_name, record_id, changed_at DESC);

ALTER TABLE public.review_feedback ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.review_audit_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS review_feedback_select_owner_admin ON public.review_feedback;
CREATE POLICY review_feedback_select_owner_admin ON public.review_feedback
FOR SELECT TO authenticated
USING (
  owner_id = auth.uid()
  OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
);
DROP POLICY IF EXISTS review_feedback_insert_admin ON public.review_feedback;
CREATE POLICY review_feedback_insert_admin ON public.review_feedback
FOR INSERT TO authenticated
WITH CHECK (
  admin_id = auth.uid()
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
);
DROP POLICY IF EXISTS review_feedback_update_admin ON public.review_feedback;
CREATE POLICY review_feedback_update_admin ON public.review_feedback
FOR UPDATE TO authenticated
USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin'))
WITH CHECK (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin'));
DROP POLICY IF EXISTS review_audit_select_owner_admin ON public.review_audit_history;
CREATE POLICY review_audit_select_owner_admin ON public.review_audit_history
FOR SELECT TO authenticated
USING (
  EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.role = 'admin')
  OR EXISTS (
    SELECT 1 FROM public.review_feedback f
    WHERE f.table_name = review_audit_history.table_name
      AND f.record_id = review_audit_history.record_id
      AND f.owner_id = auth.uid()
  )
);

CREATE OR REPLACE FUNCTION public.capture_review_audit_history()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_id uuid;
  v_user uuid;
BEGIN
  v_id := COALESCE(NEW.id, OLD.id);
  v_user := auth.uid();
  INSERT INTO public.review_audit_history(table_name, record_id, changed_by, operation, old_data, new_data)
  VALUES (
    TG_TABLE_NAME, v_id, v_user, TG_OP,
    CASE WHEN TG_OP IN ('UPDATE','DELETE') THEN to_jsonb(OLD) ELSE NULL END,
    CASE WHEN TG_OP IN ('INSERT','UPDATE') THEN to_jsonb(NEW) ELSE NULL END
  );
  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','tourist_attractions','traditional_foods',
    'village_book_corners','public_library_items','awareness_media_items',
    'activity_reports','community_career_projects'
  ] LOOP
    IF to_regclass(format('public.%I', t)) IS NOT NULL THEN
      EXECUTE format('DROP TRIGGER IF EXISTS trg_review_audit_history ON public.%I', t);
      EXECUTE format('CREATE TRIGGER trg_review_audit_history AFTER INSERT OR UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.capture_review_audit_history()', t);
    END IF;
  END LOOP;
END $$;

-- Permit the original submitter to edit their own rejected submission and resubmit.
-- Existing policies are preserved; this policy only adds the rejected-owner path.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','tourist_attractions','traditional_foods',
    'village_book_corners','activity_reports','community_career_projects'
  ] LOOP
    IF to_regclass(format('public.%I', t)) IS NOT NULL THEN
      EXECUTE format('DROP POLICY IF EXISTS owner_update_rejected_resubmit ON public.%I', t);
      EXECUTE format(
        'CREATE POLICY owner_update_rejected_resubmit ON public.%I FOR UPDATE TO authenticated USING (created_by = auth.uid() AND status = ''rejected'') WITH CHECK (created_by = auth.uid() AND status = ''pending'')',
        t
      );
    END IF;
  END LOOP;
END $$;

-- Add review status fields to modules that previously had no review status.
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'pending';
ALTER TABLE public.activity_reports
  ADD COLUMN IF NOT EXISTS rejection_reason text;
ALTER TABLE public.community_career_projects
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'pending';
ALTER TABLE public.community_career_projects
  ADD COLUMN IF NOT EXISTS rejection_reason text;

NOTIFY pgrst, 'reload schema';
