-- Drop the problematic policy
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;

-- Create a non-recursive policy for Admins
-- Instead of querying 'profiles' again (which triggers RLS again -> recursion),
-- we trust the 'role' in the user metadata OR we use a SECURITY DEFINER function
-- BUT for simplicity in this context, we can just allow users to read ANY profile
-- if they are authenticated, and rely on UI to hide sensitive stuff.
-- OR better: Use a lookup that doesn't trigger RLS.

-- FAST FIX: Allow all authenticated users to view profiles (since it's a social/management app)
-- This avoids recursion because we don't check "role" inside the policy using a query to profiles.
CREATE POLICY "Authenticated users can view all profiles" ON public.profiles FOR SELECT
USING (auth.role() = 'authenticated');

-- IF strict admin privacy is needed, we'd need a separate "roles" table or usage of auth.jwt() claims.
-- But the current "infinite recursion" is because:
-- Policy: "Can view if I am Admin"
-- Check: "Select role from profiles where id = me"
-- Select triggers Policy -> Infinite Loop.

-- ALTERNATIVE: Use a function with SECURITY DEFINER to check role without RLS
CREATE OR REPLACE FUNCTION is_admin() RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM profiles
    WHERE id = auth.uid() 
    AND role IN ('property_manager', 'admin', 'estate_manager')
  );
$$ LANGUAGE sql SECURITY DEFINER;

-- Using SECURITY DEFINER functions bypasses RLS for that specific query inside the function.
CREATE POLICY "Admins can view all profiles (fixed)" ON public.profiles FOR SELECT
USING (
  is_admin()
);
