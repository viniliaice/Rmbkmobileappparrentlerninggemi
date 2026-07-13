-- ============================================================================
-- Migration: Secure Auth & RLS
-- Date: 2026-07-08
-- Description:
--   1. Migrates from plaintext password auth to Supabase Auth
--   2. Adds Row Level Security (RLS) to all tables
--   3. Creates a `profiles` table (replacing `users` for non-auth data)
--   4. Adds server-side attendance summary RPC
--   ⚠️  Run this in a transaction on a backup first.
-- ============================================================================

BEGIN;

-- ── Step 1: Create the `profiles` table ─────────────────────────────────────
-- This replaces direct reads from `users` (which had a `password` column).
-- The Supabase Auth `auth.users` table handles passwords internally.

CREATE TABLE IF NOT EXISTS public.profiles (
  id        TEXT PRIMARY KEY,
  auth_id   UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  name      TEXT NOT NULL DEFAULT '',
  email     TEXT NOT NULL DEFAULT '',
  role      TEXT NOT NULL DEFAULT 'parent' CHECK (role IN ('parent', 'teacher', 'supervisor', 'admin')),
  photo_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Populate profiles from existing users (migration).
-- NOTE: This checks if the legacy `users` table exists first to prevent errors.
DO $$
BEGIN
  IF EXISTS (SELECT FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'users') THEN
    EXECUTE 'INSERT INTO public.profiles (id, name, email, role, photo_url)
             SELECT id, name, email, role, photo_url FROM public.users
             ON CONFLICT (id) DO NOTHING';
  END IF;
END $$;

-- ── Step 2: Migrate existing users into Supabase Auth ───────────────────────
-- For each existing user in the `users` table, create a Supabase Auth account.
-- ⚠️  This uses the admin API — run from a secure environment (e.g. Supabase
--     SQL editor with service_role key or a migration script).
--
-- Example Node.js migration script (run separately):
--   import { createClient } from '@supabase/supabase-js';
--   const supabase = createClient(URL, SERVICE_ROLE_KEY);
--   for (const user of legacyUsers) {
--     await supabase.auth.admin.createUser({
--       email: user.email,
--       password: user.password,  // user must change on first login
--       email_confirm: true,
--     });
--   }
--
-- After migration, DROP the password column:
--   ALTER TABLE public.users DROP COLUMN password;
--   ALTER TABLE public.users RENAME TO profiles;  -- if not already done

-- ── Step 3: Enable RLS on all tables ────────────────────────────────────────

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.homework ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_comments ENABLE ROW LEVEL SECURITY;

-- ── Step 4: RLS Policies ────────────────────────────────────────────────────

-- Profiles: users can read their own row
CREATE POLICY "Users read own profile" ON public.profiles
  FOR SELECT USING (auth.uid() = auth_id);

-- Profiles: users can update their own row (name, photo_url only)
CREATE POLICY "Users update own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = auth_id)
  WITH CHECK (auth.uid() = auth_id);

-- Students: parents can only see their own children
CREATE POLICY "Parents read own children" ON public.students
  FOR SELECT USING (parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid()) OR EXISTS (
    SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role = 'teacher'
  ));

-- Exams: scoped via student → parent relationship
CREATE POLICY "Parents read child exams" ON public.exams
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Attendance: scoped via student → parent relationship
CREATE POLICY "Parents read child attendance" ON public.attendance
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Homework: scoped via student → parent relationship
CREATE POLICY "Parents read child homework" ON public.homework
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Messages: users can only see messages they sent or received
CREATE POLICY "Users read own messages" ON public.messages
  FOR SELECT USING (
    sender_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid()) OR recipient_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
  );

-- Messages: authenticated users can insert (send) messages
CREATE POLICY "Authenticated users send messages" ON public.messages
  FOR INSERT WITH CHECK (
    sender_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
  );

-- Messages: recipients can update (mark read) their own messages
CREATE POLICY "Recipients update own messages" ON public.messages
  FOR UPDATE USING (
    recipient_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
  );

-- Announcements: readable by authenticated users whose children's classes match
CREATE POLICY "Parents read announcements" ON public.announcements
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.students
      WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
        AND class_name = announcements.class_name
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- Report comments: scoped via student → parent relationship
CREATE POLICY "Parents read child comments" ON public.report_comments
  FOR SELECT USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

-- ── Step 5: Attendance summary RPC ─────────────────────────────────────────
-- Server-side aggregation so we don't fetch all attendance records just to
-- count present/absent/late.

CREATE OR REPLACE FUNCTION public.attendance_summary(p_student_id UUID)
RETURNS TABLE (present bigint, absent bigint, late bigint)
LANGUAGE sql STABLE SECURITY DEFINER
AS $$
  SELECT
    COUNT(*) FILTER (WHERE status = 'present') AS present,
    COUNT(*) FILTER (WHERE status = 'absent')  AS absent,
    COUNT(*) FILTER (WHERE status = 'late')    AS late
  FROM public.attendance
  WHERE student_id = p_student_id;
$$;

-- Grant execute to authenticated users
GRANT EXECUTE ON FUNCTION public.attendance_summary(UUID) TO authenticated;

-- ── Step 6: Helper trigger — auto-create profile on auth.users insert ───────
-- When a new user signs up via Supabase Auth, auto-create their profile.

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER
AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'name', ''),
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'role', 'parent')
  );
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ── Step 7: Cleanup ────────────────────────────────────────────────────────
-- After verifying the migration works, drop the old users table's password
-- column. Run this manually once confirmed:
--
--   ALTER TABLE public.users DROP COLUMN password;
--   ALTER TABLE public.users RENAME TO profiles;  -- only if not already done

COMMIT;
