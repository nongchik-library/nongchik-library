-- Nongchik Learning Hub: ซ่อม Public Views สำหรับคลัง YouTube
-- รันใน Supabase SQL Editor หลังสำรองฐานข้อมูลแล้ว
-- สร้าง/แทนที่เฉพาะ VIEW ไม่ลบหรือแก้ไขข้อมูลในตารางต้นฉบับ

DO $$
DECLARE
  t text;
  view_name text;
  has_status boolean;
  has_public boolean;
  has_created boolean;
  predicate text;
  excluded text[] := ARRAY[
    'created_by','rejection_reason','contact_phone','contact_line','contact_facebook',
    'contact_tiktok','first_name','last_name','birth_date','gender','education_level',
    'person_photo_drive_id','contact','phone','telephone','email','line_id','facebook',
    'citizen_id','national_id','address_detail'
  ];
  tables text[] := ARRAY[
    'learning_resources','local_wisdom','local_scholars','community_book_houses',
    'subdistrict_learning_centers','tourist_attractions','traditional_foods',
    'village_book_corners','community_career_projects'
  ];
BEGIN
  FOREACH t IN ARRAY tables LOOP
    IF to_regclass(format('public.%I', t)) IS NULL THEN
      RAISE NOTICE 'Skip %, table not found', t;
      CONTINUE;
    END IF;

    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name=t AND column_name='status') INTO has_status;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name=t AND column_name='is_public') INTO has_public;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name=t AND column_name='created_at') INTO has_created;

    IF NOT has_public THEN
      EXECUTE format('ALTER TABLE public.%I ADD COLUMN is_public boolean NOT NULL DEFAULT false', t);
    END IF;

    predicate := 'x.is_public = true';
    IF has_status THEN predicate := predicate || ' AND x.status = ''approved'''; END IF;

    view_name := 'public_' || t;
    EXECUTE format('DROP VIEW IF EXISTS public.%I', view_name);
    EXECUTE format(
      'CREATE VIEW public.%I WITH (security_barrier=true) AS SELECT x.id, %s AS created_at, (to_jsonb(x) - $1) AS data FROM public.%I x WHERE %s',
      view_name,
      CASE WHEN has_created THEN 'x.created_at' ELSE 'NULL::timestamptz' END,
      t,
      predicate
    ) USING excluded;
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC', view_name);
    EXECUTE format('GRANT SELECT ON public.%I TO anon, authenticated', view_name);
    RAISE NOTICE 'Created %', view_name;
  END LOOP;
END $$;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
NOTIFY pgrst, 'reload schema';

-- ตรวจจำนวนข้อมูลที่เผยแพร่ในแต่ละ View
SELECT 'public_learning_resources' AS view_name, count(*) AS published_rows FROM public.public_learning_resources
UNION ALL SELECT 'public_local_wisdom', count(*) FROM public.public_local_wisdom
UNION ALL SELECT 'public_local_scholars', count(*) FROM public.public_local_scholars
UNION ALL SELECT 'public_community_book_houses', count(*) FROM public.public_community_book_houses
UNION ALL SELECT 'public_subdistrict_learning_centers', count(*) FROM public.public_subdistrict_learning_centers
UNION ALL SELECT 'public_tourist_attractions', count(*) FROM public.public_tourist_attractions
UNION ALL SELECT 'public_traditional_foods', count(*) FROM public.public_traditional_foods
UNION ALL SELECT 'public_village_book_corners', count(*) FROM public.public_village_book_corners
UNION ALL SELECT 'public_community_career_projects', count(*) FROM public.public_community_career_projects;
