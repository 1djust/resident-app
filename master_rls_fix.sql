-- MASTER RLS FIX
-- Run this in Supabase SQL Editor to fix visibility and permission issues.

-- 1. Create Helper Function to check Admin status safely (bypasses RLS)
CREATE OR REPLACE FUNCTION is_admin() RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() 
    AND role IN ('property_manager', 'admin', 'estate_manager')
  );
$$ LANGUAGE sql SECURITY DEFINER;

-- 2. Streets Table Policies
ALTER TABLE public.streets ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can view streets" ON public.streets;
DROP POLICY IF EXISTS "Public can view active streets" ON public.streets;
DROP POLICY IF EXISTS "Admins can manage streets" ON public.streets;
DROP POLICY IF EXISTS "Admins can insert streets" ON public.streets;
DROP POLICY IF EXISTS "Admins can update streets" ON public.streets;
DROP POLICY IF EXISTS "Admins can delete streets" ON public.streets;

-- Allow EVERYONE (including Anon/Residents) to view ALL streets
-- This ensures they can select their street during onboarding
CREATE POLICY "Public can view streets" ON public.streets FOR SELECT
USING (true);

-- Allow Admins to Manage Streets
CREATE POLICY "Admins can insert streets" ON public.streets FOR INSERT
WITH CHECK (is_admin());

CREATE POLICY "Admins can update streets" ON public.streets FOR UPDATE
USING (is_admin());

CREATE POLICY "Admins can delete streets" ON public.streets FOR DELETE
USING (is_admin());

-- 3. Houses Table Policies
ALTER TABLE public.houses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public can view houses" ON public.houses;
DROP POLICY IF EXISTS "Public can view active houses" ON public.houses;
DROP POLICY IF EXISTS "Admins can manage houses" ON public.houses;
DROP POLICY IF EXISTS "Admins can insert houses" ON public.houses;
DROP POLICY IF EXISTS "Admins can update houses" ON public.houses;
DROP POLICY IF EXISTS "Admins can delete houses" ON public.houses;

-- Allow EVERYONE to view ALL houses
CREATE POLICY "Public can view houses" ON public.houses FOR SELECT
USING (true);

-- Allow Admins to Manage Houses
CREATE POLICY "Admins can insert houses" ON public.houses FOR INSERT
WITH CHECK (is_admin());

CREATE POLICY "Admins can update houses" ON public.houses FOR UPDATE
USING (is_admin());

CREATE POLICY "Admins can delete houses" ON public.houses FOR DELETE
USING (is_admin());

-- 4. Profiles Table Policies (Fix Infinite Recursion)
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone." ON public.profiles;
DROP POLICY IF EXISTS "Authenticated users can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;

-- Allow Authenticated users (Residents & Admins) to view ALL profiles
-- This is needed so Residents can see Property Manager details and vice versa
-- Using (true) for SELECT is safe for basic profile info in this context
CREATE POLICY "Authenticated users can view all profiles" ON public.profiles FOR SELECT
USING (auth.role() = 'authenticated');

-- Keep strict write access (Users can only edit their own)
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;

CREATE POLICY "Users can insert their own profile" ON public.profiles FOR INSERT
WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE
USING (auth.uid() = id);

-- Allow Admins to update any profile (e.g. approving residents)
CREATE POLICY "Admins can update any profile" ON public.profiles FOR UPDATE
USING (is_admin());

