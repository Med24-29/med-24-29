-- ============================================================================
-- تحذير: ملف تاريخي فقط — لا تشغّله.
-- WARNING: HISTORICAL FILE ONLY — DO NOT RUN.
-- أجزاء منه لا تطابق مخطط قاعدة البيانات الحالي، وتشغيله قد يغيّر سياسات
-- أو جداول بصورة غير مقصودة. التغييرات الرسمية موجودة في supabase/migrations/.
-- ============================================================================

-- =============================================================================
-- Med 24-29 | Optional Supabase Upgrades (Phase 2 / Cloud Sync & Community)
-- شغّل الملف ده في Supabase SQL Editor وقت ما تحب تفعّل الميزات المشتركة بين
-- كل الطلاب (إعلانات الدفعة، مواعيد الامتحانات الرسمية، High-Yield، لايكات الكومنتات،
-- ومزامنة بنك غلطاتي والـ Streak على السحابة).
-- المنصة الحالية شغالة 100% حتى بدون تشغيل الملف ده!
-- =============================================================================

-- 1) علامة High-Yield رسمية على المحاضرات والكويزات
ALTER TABLE IF EXISTS public.lectures
  ADD COLUMN IF NOT EXISTS is_high_yield boolean NOT NULL DEFAULT false;

-- 2) جدول إعلانات الدفعة / لوحة التنبيهات السريعة (تظهر لكل الطلبة في الرئيسية)
CREATE TABLE IF NOT EXISTS public.announcements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  body text,
  kind text NOT NULL DEFAULT 'info' CHECK (kind IN ('info', 'exam', 'urgent', 'poll')),
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can read active announcements" ON public.announcements;
CREATE POLICY "Anyone can read active announcements"
  ON public.announcements FOR SELECT
  USING (is_active = true);

DROP POLICY IF EXISTS "Leaders manage announcements" ON public.announcements;
CREATE POLICY "Leaders manage announcements"
  ON public.announcements FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND (p.role = 'leader' OR p.is_super_admin = true)
    )
  );

-- 3) جدول مواعيد الامتحانات الرسمية المشتركة لكل الدفعة
CREATE TABLE IF NOT EXISTS public.exams (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id uuid REFERENCES public.subjects(id) ON DELETE SET NULL,
  title text NOT NULL,
  exam_date date NOT NULL,
  is_deleted boolean NOT NULL DEFAULT false,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.exams ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can read exams" ON public.exams;
CREATE POLICY "Anyone can read exams"
  ON public.exams FOR SELECT
  USING (is_deleted = false);

DROP POLICY IF EXISTS "Leaders manage exams" ON public.exams;
CREATE POLICY "Leaders manage exams"
  ON public.exams FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND (p.role = 'leader' OR p.is_super_admin = true)
    )
  );

-- 4) لايكات "مفيد" على الكومنتات
CREATE TABLE IF NOT EXISTS public.comment_votes (
  comment_id uuid NOT NULL REFERENCES public.comments(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (comment_id, user_id)
);

ALTER TABLE public.comment_votes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Anyone can read comment votes" ON public.comment_votes;
CREATE POLICY "Anyone can read comment votes"
  ON public.comment_votes FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "Users manage own votes" ON public.comment_votes;
CREATE POLICY "Users manage own votes"
  ON public.comment_votes FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 5) مزامنة بنك غلطاتي (Wrong Answers) بين الموبايل والتابلت
CREATE TABLE IF NOT EXISTS public.wrong_answers (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  mcq_id uuid NOT NULL REFERENCES public.mcqs(id) ON DELETE CASCADE,
  wrong_count int NOT NULL DEFAULT 1,
  last_wrong_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, mcq_id)
);

ALTER TABLE public.wrong_answers ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own wrong answers" ON public.wrong_answers;
CREATE POLICY "Users manage own wrong answers"
  ON public.wrong_answers FOR ALL
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 6) حفظ الـ Streak اليومي لكل طالب على السحابة
ALTER TABLE IF EXISTS public.profiles
  ADD COLUMN IF NOT EXISTS study_streak int NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS last_study_date date;
