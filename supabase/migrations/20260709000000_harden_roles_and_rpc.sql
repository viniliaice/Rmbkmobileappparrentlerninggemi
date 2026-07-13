-- ============================================================================
-- Migration: Harden Roles & RPC & Secure Progress
-- Date: 2026-07-09
-- Description:
--   1. Re-creates `handle_new_user` trigger to ignore client-controlled metadata role.
--   2. Adds `prevent_role_escalation` trigger to prevent updating profiles.role except via service_role.
--   3. Hardens `attendance_summary` RPC with explicit caller verification and safe search_path.
--   4. Defines and secures the `student_lesson_progress` table and RLS policies.
--   5. Adds INSERT policy for users to create their own parent profiles safely if missing.
-- ============================================================================

BEGIN;

-- ── 1. Re-create handle_new_user trigger securely ───────────────────────────
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER
AS $$
BEGIN
  INSERT INTO public.profiles (id, auth_id, name, email, role)
  VALUES (
    NEW.id::text, -- Default parent business ID to the UUID string
    NEW.id,       -- auth_id UUID
    COALESCE(NEW.raw_user_meta_data->>'name', ''),
    NEW.email,
    'parent' -- Safe server-controlled default role, ignore raw_user_meta_data->>'role'
  );
  RETURN NEW;
END;
$$;

-- ── 2. Add role escalation prevention trigger ───────────────────────────────
CREATE OR REPLACE FUNCTION public.prevent_role_escalation()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER
AS $$
BEGIN
  IF NEW.role IS DISTINCT FROM OLD.role THEN
    -- If the caller is not the system/service_role, reject role changes
    IF current_setting('role', true) <> 'service_role' THEN
      RAISE EXCEPTION 'Access Denied: You are not authorized to modify user roles.';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS check_role_update ON public.profiles;
CREATE TRIGGER check_role_update
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_role_escalation();

-- ── 3. Secure attendance summary RPC ─────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.attendance_summary(p_student_id UUID)
RETURNS TABLE (present bigint, absent bigint, late bigint)
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Verify caller authorization using authoritative profiles.auth_id
  IF NOT EXISTS (
    SELECT 1 FROM public.students
    WHERE id = p_student_id AND parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
  ) AND NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
  ) THEN
    RAISE EXCEPTION 'Access Denied: You are not authorized to access this student''s attendance summary.';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(COUNT(*) FILTER (WHERE status = 'present'), 0)::bigint AS present,
    COALESCE(COUNT(*) FILTER (WHERE status = 'absent'), 0)::bigint AS absent,
    COALESCE(COUNT(*) FILTER (WHERE status = 'late'), 0)::bigint AS late
  FROM public.attendance
  WHERE student_id = p_student_id;
END;
$$;

-- Grant execution to authenticated users
GRANT EXECUTE ON FUNCTION public.attendance_summary(UUID) TO authenticated;

-- ── 4. Create and secure student_lesson_progress table ───────────────────────
CREATE TABLE IF NOT EXISTS public.student_lesson_progress (
  student_id UUID NOT NULL REFERENCES public.students(id) ON DELETE CASCADE,
  lesson_id TEXT NOT NULL,
  completed BOOLEAN NOT NULL DEFAULT false,
  xp_earned INT NOT NULL DEFAULT 0 CHECK (xp_earned >= 0 AND xp_earned <= 5000), -- prevent absurdly large XP farming values
  total_attempts INT NOT NULL DEFAULT 0 CHECK (total_attempts >= 0),
  correct_count INT NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
  total_activities INT NOT NULL DEFAULT 0 CHECK (total_activities >= 0),
  time_spent_seconds INT NOT NULL DEFAULT 0 CHECK (time_spent_seconds >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  completed_at TIMESTAMPTZ,
  PRIMARY KEY (student_id, lesson_id)
);

-- Index for fast lookup by student
CREATE INDEX IF NOT EXISTS idx_student_lesson_progress_student_id
  ON public.student_lesson_progress(student_id);

-- Enable RLS
ALTER TABLE public.student_lesson_progress ENABLE ROW LEVEL SECURITY;

-- RLS policies mapped against student.parent_id -> profiles.id -> profiles.auth_id
CREATE POLICY "Parents read own children progress"
  ON public.student_lesson_progress FOR SELECT
  USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    ) OR EXISTS (
      SELECT 1 FROM public.profiles WHERE auth_id = auth.uid() AND role IN ('teacher', 'supervisor', 'admin')
    )
  );

CREATE POLICY "Parents insert own children progress"
  ON public.student_lesson_progress FOR INSERT
  WITH CHECK (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    )
  );

CREATE POLICY "Parents update own children progress"
  ON public.student_lesson_progress FOR UPDATE
  USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    )
  )
  WITH CHECK (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    )
  );

CREATE POLICY "Parents delete own children progress"
  ON public.student_lesson_progress FOR DELETE
  USING (
    student_id IN (
      SELECT id FROM public.students WHERE parent_id IN (SELECT id FROM public.profiles WHERE auth_id = auth.uid())
    )
  );

-- ── 5. Add INSERT policy for profiles ────────────────────────────────────────
-- Allows authenticated users to safely insert their own profile with the role forced to 'parent'
CREATE POLICY "Users insert own profile" ON public.profiles
  FOR INSERT WITH CHECK (auth.uid() = auth_id AND role = 'parent');

COMMIT;
