-- 1. Drop existing policies to avoid "already exists" errors
DROP POLICY IF EXISTS "Admins can insert any profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can delete any profile" ON public.profiles;

-- 2. Allow Admins to Insert Profiles (for creating guards/residents)
CREATE POLICY "Admins can insert any profile" ON public.profiles FOR INSERT
WITH CHECK (is_admin());

-- 3. Ensure Admins can also delete profiles if needed (for cleanup)
CREATE POLICY "Admins can delete any profile" ON public.profiles FOR DELETE
USING (is_admin());
