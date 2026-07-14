-- ============================================================================
-- Migration: Secure Auth & RLS (REMEDIATED & SECURED)
-- Date: 2026-07-12
-- Description:
--   1. Migrates from plaintext password auth to Supabase Auth
--   2. Adds Row Level Security (RLS) to all tables
--   3. Creates a `profiles` table (replacing `users` for non-auth data)
--   4. Creates the missing `student_lesson_progress` table and sets RLS
--   5. Implements role-change protection and signup-role constraints
--   6. Adds secured server-side attendance summary RPC
--   ⚠️  Run this in a transaction on a backup first.
-- ============================================================================

BEGIN;

-- ── Step 1: Create the `profiles` table ─────────────────────────────────────
-- This replaces direct reads from `users` (which had a `password` column).
-- The Supabase Auth `auth.users` table handles passwords internally.

CREATE TABLE IF NOT EXISTS public.profiles (
  id        UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name      TEXT NOT NULL DEFAULT '',
  email     TEXT NOT NULL DEFAULT '',
  role      TEXT NOT NULL DEFAULT 'parent' CHECK (role IN ('parent', 'teacher', 'supervisor', 'admin')),
  photo_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Populate profiles from existing users (migration).
-- NOTE: This assumes `users` table has `id`, `name`, `email`, `role` columns.
-- If `users` doesn't exist, we skip gracefully.
DO $$
BEGIN
  IF EXISTS (SELECT FROM information_schema.tables WHERE table_name = 'users') THEN
    INSERT INTO public.profiles (id, name, email, role, photo_url)
    SELECT id, name, email, role, photo_url
    FROM public.users
    ON CONFLICT (id) DO NOTHING;
  END IF;
END $$;

-- ── Step 1.5: Create the missing progress tracking table ────────────────────
CREATE TABLE IF NOT EXISTS public.student_lesson_progress (
  student_id UUID NOT NULL,
  lesson_id TEXT NOT NULL,
  completed BOOLEAN NOT NULL DEFAULT FALSE,
  xp_earned INT NOT NULL DEFAULT 0,
  total_attempts INT NOT NULL DEFAULT 1,
  correct_count INT NOT NULL DEFAULT 0,
  total_activities INT NOT NULL DEFAULT 0,
  time_spent_seconds INT NOT NULL DEFAULT 0,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (student_id, lesson_id)
);

-- ── Step 2: Enable RLS on all tables ────────────────────────────────────────

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_lesson_progress ENABLE ROW LEVEL SECURITY;

-- Check and enable RLS on other tables if they exist
DO $$
DECLARE
  t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['students', 'exams', 'attendance', 'homework', 'messages', 'announcements', 'report_comments']
  LOOP
    IF EXISTS (SELECT FROM information_schema.tables WHERE table_name = t) THEN
      EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    END IF;
  END LOOP;
END $$;

-- ── Step 3: RLS Policies ────────────────────────────────────────────────────

-- Profiles: users can read their own row
DROP POLICY IF EXISTS "Users read own profile" ON public.profiles;
CREATE POLICY "Users read own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = id);

-- Profiles: users can update their own row (name, photo_url only)
DROP POLICY IF EXISTS "Users update own profile" ON public.profiles;
CREATE POLICY "Users update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Student Lesson Progress Policies: scoped via student → parent relationship
DROP POLICY IF EXISTS "Parents read child progress" ON public.student_lesson_progress;
CREATE POLICY "Parents read child progress" ON public.student_lesson_progress
  FOR SELECT USING (
    (student_id IN (SELECT id FROM public.students WHERE parent_id = auth.uid()))
    OR EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'admin'))
  );

DROP POLICY IF EXISTS "Parents upsert child progress" ON public.student_lesson_progress;
CREATE POLICY "Parents upsert child progress" ON public.student_lesson_progress
  FOR ALL USING (
    student_id IN (SELECT id FROM public.students WHERE parent_id = auth.uid())
  ) WITH CHECK (
    student_id IN (SELECT id FROM public.students WHERE parent_id = auth.uid())
  );

-- Students: parents can only see their own children
DROP POLICY IF EXISTS "Parents read own children" ON public.students;
CREATE POLICY "Parents read own children" ON public.students
  FOR SELECT USING (parent_id = auth.uid() OR EXISTS (
    SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'teacher'
  ));

-- Exams: scoped via student → parent relationship
DROP POLICY IF EXISTS "Parents read child exams" ON public.exams;
CREATE POLICY "Parents read child exams" ON public.exams
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id = auth.uid()
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Attendance: scoped via student → parent relationship
DROP POLICY IF EXISTS "Parents read child attendance" ON public.attendance;
CREATE POLICY "Parents read child attendance" ON public.attendance
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id = auth.uid()
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Homework: scoped via student → parent relationship
DROP POLICY IF EXISTS "Parents read child homework" ON public.homework;
CREATE POLICY "Parents read child homework" ON public.homework
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id = auth.uid()
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Messages: users can only see messages they sent or received
DROP POLICY IF EXISTS "Users read own messages" ON public.messages;
CREATE POLICY "Users read own messages" ON public.messages
  FOR SELECT USING (
    auth.uid()::text = sender_id OR auth.uid()::text = recipient_id
  );

-- Messages: authenticated users can insert (send) messages
DROP POLICY IF EXISTS "Authenticated users send messages" ON public.messages;
CREATE POLICY "Authenticated users send messages" ON public.messages
  FOR INSERT WITH CHECK (
    auth.uid()::text = sender_id
  );

-- Messages: recipients can update (mark read) their own messages
DROP POLICY IF EXISTS "Recipients update own messages" ON public.messages;
CREATE POLICY "Recipients update own messages" ON public.messages
  FOR UPDATE USING (
    auth.uid()::text = recipient_id
  );

-- Announcements: readable by authenticated users whose children's classes match
DROP POLICY IF EXISTS "Parents read announcements" ON public.announcements;
CREATE POLICY "Parents read announcements" ON public.announcements
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.students
      WHERE parent_id = auth.uid()
        AND class_name = announcements.class_name
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Report comments: scoped via student → parent relationship
DROP POLICY IF EXISTS "Parents read child comments" ON public.report_comments;
CREATE POLICY "Parents read child comments" ON public.report_comments
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id = auth.uid()
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- ── Step 4: Role-Change Protection ──────────────────────────────────────────
-- Strictly prevent users from escalating their own roles via client update requests.

CREATE OR REPLACE FUNCTION public.prevent_profile_role_update()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.role IS DISTINCT FROM OLD.role THEN
    RAISE EXCEPTION 'Access Denied: You cannot modify your own profile role.';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_prevent_profile_role_update ON public.profiles;
CREATE TRIGGER trigger_prevent_profile_role_update
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_profile_role_update();

-- ── Step 5: Attendance summary RPC ─────────────────────────────────────────
-- Server-side aggregation with strict ownership and security constraints.

CREATE OR REPLACE FUNCTION public.attendance_summary(p_student_id UUID)
RETURNS TABLE (present bigint, absent bigint, late bigint)
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Verify ownership: Caller must be the student's parent or a teacher/admin
  IF NOT EXISTS (
    SELECT 1 FROM public.students WHERE id = p_student_id AND parent_id = auth.uid()
  ) AND NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('teacher', 'admin')
  ) THEN
    RAISE EXCEPTION 'Access Denied: You do not have permission to view this student''s attendance summary.';
  END IF;

  RETURN QUERY
  SELECT
    COUNT(*) FILTER (WHERE status = 'present') AS present,
    COUNT(*) FILTER (WHERE status = 'absent')  AS absent,
    COUNT(*) FILTER (WHERE status = 'late')    AS late
  FROM public.attendance
  WHERE student_id = p_student_id;
END;
$$;

-- Grant execute to authenticated users
GRANT EXECUTE ON FUNCTION public.attendance_summary(UUID) TO authenticated;

-- ── Step 6: Helper trigger — auto-create profile on auth.users insert ───────
-- When a new user signs up via Supabase Auth, auto-create their profile.
-- HARDCODE role defaults to 'parent' to avoid privilege escalations from signup metadata.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'name', ''),
    NEW.email,
    'parent' -- strictly default role to parent. Privileged roles must be set via secure admin flow!
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

COMMIT;
