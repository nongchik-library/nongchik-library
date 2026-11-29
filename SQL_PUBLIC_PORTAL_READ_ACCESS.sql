-- เปิดให้ผู้ใช้งานทั่วไปอ่านข้อมูลในคลังความรู้ได้โดยไม่ต้องเข้าสู่ระบบ
-- ใช้กับหน้าประชาชน/ผู้เรียนเท่านั้น ไม่มีสิทธิ์ INSERT / UPDATE / DELETE
-- หมายเหตุ: นโยบายนี้เปิดให้อ่านข้อมูลทุกแถวใน 10 ตารางที่ระบุ

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'learning_resources',
    'local_wisdom',
    'local_scholars',
    'community_book_houses',
    'subdistrict_learning_centers',
    'tourist_attractions',
    'traditional_foods',
    'village_book_corners',
    'community_career_projects',
    'activity_reports'
  ] LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP POLICY IF EXISTS public_read_portal ON public.%I', t);
    EXECUTE format('CREATE POLICY public_read_portal ON public.%I FOR SELECT TO anon USING (true)', t);
  END LOOP;
END $$;
GRANT USAGE ON SCHEMA public TO anon;
GRANT SELECT ON TABLE
  public.learning_resources,
  public.local_wisdom,
  public.local_scholars,
  public.community_book_houses,
  public.subdistrict_learning_centers,
  public.tourist_attractions,
  public.traditional_foods,
  public.village_book_corners,
  public.community_career_projects,
  public.activity_reports
TO anon;
