-- ============================================================
-- 12 - Arabic catalogue
-- Run after supabase/schema.sql and the seed parts.
--
-- The app is Arabic and English. When the locale is Arabic every visible word is
-- Arabic, including exercise names and instructions, so the catalogue carries
-- Arabic columns next to the English ones. English stays the source of truth for
-- search; Arabic search runs over name_ar as a second index.
--
-- The taxonomy (body part, equipment, muscle) is a closed vocabulary, so it lives
-- in its own table with one canonical Arabic term per English term, and rows
-- reference it by the English term. One term, one translation, no drift.
-- ============================================================

begin;

alter table public.exercise_catalogue
  add column if not exists name_ar text,
  add column if not exists instructions_ar text[];

create table if not exists public.catalogue_terms (
  kind    text not null check (kind in ('body_part','equipment','muscle')),
  term_en text not null,
  term_ar text not null,
  primary key (kind, term_en)
);

alter table public.catalogue_terms enable row level security;

drop policy if exists "catalogue terms readable by signed in users" on public.catalogue_terms;
create policy "catalogue terms readable by signed in users"
  on public.catalogue_terms for select
  to authenticated
  using (true);

grant select on public.catalogue_terms to authenticated;

insert into public.catalogue_terms (kind, term_en, term_ar) values
  ('body_part', 'back', 'الظهر'),
  ('body_part', 'cardio', 'كارديو'),
  ('body_part', 'chest', 'الصدر'),
  ('body_part', 'full body', 'الجسم كله'),
  ('body_part', 'lower arms', 'الساعد'),
  ('body_part', 'lower legs', 'الساق'),
  ('body_part', 'neck', 'الرقبة'),
  ('body_part', 'shoulders', 'الكتف'),
  ('body_part', 'upper arms', 'الذراع'),
  ('body_part', 'upper legs', 'الفخذ'),
  ('body_part', 'waist', 'الوسط'),
  ('equipment', 'assisted', 'جهاز بمساعدة'),
  ('equipment', 'band', 'أستيك'),
  ('equipment', 'barbell', 'بار'),
  ('equipment', 'body weight', 'وزن الجسم'),
  ('equipment', 'bosu ball', 'كرة بوسو'),
  ('equipment', 'cable', 'كابل'),
  ('equipment', 'dumbbell', 'دمبل'),
  ('equipment', 'elliptical machine', 'جهاز إليبتيكال'),
  ('equipment', 'ez barbell', 'بار متعرج'),
  ('equipment', 'hammer', 'هامر'),
  ('equipment', 'kettlebell', 'كيتل بيل'),
  ('equipment', 'leverage machine', 'جهاز'),
  ('equipment', 'medicine ball', 'كرة طبية'),
  ('equipment', 'olympic barbell', 'بار أولمبي'),
  ('equipment', 'resistance band', 'أستيك مقاومة'),
  ('equipment', 'roller', 'أسطوانة'),
  ('equipment', 'rope', 'حبل'),
  ('equipment', 'skierg machine', 'جهاز سكي إرج'),
  ('equipment', 'sled machine', 'جهاز سليد'),
  ('equipment', 'smith machine', 'سميث'),
  ('equipment', 'stability ball', 'كرة توازن'),
  ('equipment', 'stationary bike', 'عجلة ثابتة'),
  ('equipment', 'stepmill machine', 'جهاز ستيب ميل'),
  ('equipment', 'tire', 'إطار'),
  ('equipment', 'trap bar', 'تراب بار'),
  ('equipment', 'upper body ergometer', 'جهاز دراجة لليد'),
  ('equipment', 'weighted', 'بأوزان'),
  ('equipment', 'wheel roller', 'عجلة أسطوانة'),
  ('muscle', 'abductors', 'العضلات المُبعِّدة'),
  ('muscle', 'abs', 'عضلات البطن'),
  ('muscle', 'adductors', 'العضلات المُقرِّبة'),
  ('muscle', 'biceps', 'البايسبس'),
  ('muscle', 'calves', 'السمانة'),
  ('muscle', 'cardiovascular system', 'الجهاز الدوري'),
  ('muscle', 'forearms', 'الساعد'),
  ('muscle', 'front delts', 'الكتف الأمامي'),
  ('muscle', 'glutes', 'عضلات المؤخرة'),
  ('muscle', 'hamstrings', 'الخلفية (هامسترينج)'),
  ('muscle', 'lats', 'اللاتس'),
  ('muscle', 'levator scapulae', 'رافعة الكتف'),
  ('muscle', 'obliques', 'العضلات الجانبية'),
  ('muscle', 'pectorals', 'الصدر'),
  ('muscle', 'quads', 'الأمامية (كواد)'),
  ('muscle', 'rear delts', 'الكتف الخلفي'),
  ('muscle', 'serratus anterior', 'المنشوري'),
  ('muscle', 'shins', 'أمام الساق'),
  ('muscle', 'side delts', 'الكتف الجانبي'),
  ('muscle', 'spine', 'العمود الفقري'),
  ('muscle', 'traps', 'الترابيس'),
  ('muscle', 'triceps', 'الترايسبس'),
  ('muscle', 'upper back', 'أعلى الظهر'),
  ('muscle', 'abdominals', 'عضلات البطن'),
  ('muscle', 'ankle stabilizers', 'مثبتات الكاحل'),
  ('muscle', 'ankles', 'الكاحل'),
  ('muscle', 'back', 'الظهر'),
  ('muscle', 'brachialis', 'العضلة العضدية'),
  ('muscle', 'chest', 'الصدر'),
  ('muscle', 'core', 'منتصف الجسم'),
  ('muscle', 'feet', 'القدم'),
  ('muscle', 'grip muscles', 'عضلات القبضة'),
  ('muscle', 'groin', 'منطقة الأعلى الداخلي'),
  ('muscle', 'hands', 'اليد'),
  ('muscle', 'hip flexors', 'مثنيات الحوض'),
  ('muscle', 'inner thighs', 'داخل الفخذ'),
  ('muscle', 'latissimus dorsi', 'اللاتس'),
  ('muscle', 'lower abs', 'أسفل البطن'),
  ('muscle', 'lower back', 'أسفل الظهر'),
  ('muscle', 'quadriceps', 'الأمامية (كواد)'),
  ('muscle', 'rhomboids', 'المعيّنة'),
  ('muscle', 'rotator cuff', 'الكفة المدورة'),
  ('muscle', 'soleus', 'السمانة العميقة'),
  ('muscle', 'sternocleidomastoid', 'العضلة الرقبية'),
  ('muscle', 'trapezius', 'الترابيس'),
  ('muscle', 'upper chest', 'أعلى الصدر'),
  ('muscle', 'wrist extensors', 'باسطات الرسغ'),
  ('muscle', 'wrist flexors', 'مثنيات الرسغ'),
  ('muscle', 'wrists', 'الرسغ')
on conflict (kind, term_en) do update set term_ar = excluded.term_ar;

-- Arabic search: a trigram index over the translated name, so typing either
-- language finds the row.
create extension if not exists pg_trgm;
create index if not exists exercise_catalogue_name_ar_trgm
  on public.exercise_catalogue using gin (name_ar gin_trgm_ops);

commit;
