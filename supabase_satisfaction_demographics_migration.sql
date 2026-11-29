-- Nongchik Library: optional anonymous demographic fields for satisfaction surveys.
-- Safe additive migration: existing survey responses are preserved.
-- No names, email addresses, phone numbers, IP addresses, or account IDs are added.

alter table public.learning_resource_satisfaction
  add column if not exists gender text,
  add column if not exists age_range text,
  add column if not exists education_level text;

alter table public.nongchik_library_satisfaction
  add column if not exists gender text,
  add column if not exists age_range text,
  add column if not exists education_level text;

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'learning_resource_satisfaction_gender_check') then
    alter table public.learning_resource_satisfaction
      add constraint learning_resource_satisfaction_gender_check
      check (gender is null or gender in ('ชาย','หญิง','อื่น ๆ','ไม่ประสงค์ระบุ'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'learning_resource_satisfaction_age_range_check') then
    alter table public.learning_resource_satisfaction
      add constraint learning_resource_satisfaction_age_range_check
      check (age_range is null or age_range in ('ต่ำกว่า 15 ปี','15–19 ปี','20–29 ปี','30–39 ปี','40–49 ปี','50–59 ปี','60 ปีขึ้นไป'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'learning_resource_satisfaction_education_level_check') then
    alter table public.learning_resource_satisfaction
      add constraint learning_resource_satisfaction_education_level_check
      check (education_level is null or education_level in ('ต่ำกว่าประถมศึกษา','ประถมศึกษา','มัธยมศึกษาตอนต้น','มัธยมศึกษาตอนปลาย / ปวช.','อนุปริญญา / ปวส.','ปริญญาตรี','สูงกว่าปริญญาตรี','ไม่ประสงค์ระบุ'));
  end if;

  if not exists (select 1 from pg_constraint where conname = 'nongchik_library_satisfaction_gender_check') then
    alter table public.nongchik_library_satisfaction
      add constraint nongchik_library_satisfaction_gender_check
      check (gender is null or gender in ('ชาย','หญิง','อื่น ๆ','ไม่ประสงค์ระบุ'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'nongchik_library_satisfaction_age_range_check') then
    alter table public.nongchik_library_satisfaction
      add constraint nongchik_library_satisfaction_age_range_check
      check (age_range is null or age_range in ('ต่ำกว่า 15 ปี','15–19 ปี','20–29 ปี','30–39 ปี','40–49 ปี','50–59 ปี','60 ปีขึ้นไป'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'nongchik_library_satisfaction_education_level_check') then
    alter table public.nongchik_library_satisfaction
      add constraint nongchik_library_satisfaction_education_level_check
      check (education_level is null or education_level in ('ต่ำกว่าประถมศึกษา','ประถมศึกษา','มัธยมศึกษาตอนต้น','มัธยมศึกษาตอนปลาย / ปวช.','อนุปริญญา / ปวส.','ปริญญาตรี','สูงกว่าปริญญาตรี','ไม่ประสงค์ระบุ'));
  end if;
end $$;

-- Refresh PostgREST schema cache so the new optional columns are visible to the app.
notify pgrst, 'reload schema';
