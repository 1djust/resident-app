-- 1. Re-apply RLS Policies (Just to be safe)
DROP POLICY IF EXISTS "Admins can insert any profile" ON public.profiles;
CREATE POLICY "Admins can insert any profile" ON public.profiles FOR INSERT
WITH CHECK (is_admin());

DROP POLICY IF EXISTS "Admins can delete any profile" ON public.profiles;
CREATE POLICY "Admins can delete any profile" ON public.profiles FOR DELETE
USING (is_admin());

-- 2. Rescue Orphaned Users
-- This finds any user who signed up but (due to previous errors) has no profile.
-- It creates a default 'security_guard' profile for them so you can log in.
INSERT INTO public.profiles (id, email, role, full_name, is_active, created_at)
SELECT 
  au.id, 
  au.email, 
  'security_guard', 
  'Rescued Guard', 
  true, 
  NOW()
FROM auth.users au
LEFT JOIN public.profiles pp ON au.id = pp.id
WHERE pp.id IS NULL;
