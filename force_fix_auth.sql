-- 1. Ensure 'house_id' column exists
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS house_id UUID REFERENCES public.houses(id) ON DELETE SET NULL;

-- 2. Drop existing Policies to avoid "policy already exists" error
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone." ON public.profiles;
DROP POLICY IF EXISTS "Users can insert their own profile." ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile." ON public.profiles;

-- 3. Re-Enable RLS just in case
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- 4. Re-Create Policies
-- Allow users to insert their *own* profile during signup
CREATE POLICY "Users can insert their own profile" ON public.profiles FOR INSERT
WITH CHECK (auth.uid() = id);

-- Allow users to read their *own* profile
CREATE POLICY "Users can view own profile" ON public.profiles FOR SELECT
USING (auth.uid() = id);

-- Allow users to update their *own* profile
CREATE POLICY "Users can update own profile" ON public.profiles FOR UPDATE
USING (auth.uid() = id);

-- Allow Admins (property_manager, etc) to view ALL profiles
CREATE POLICY "Admins can view all profiles" ON public.profiles FOR SELECT
USING (
  exists (
    select 1 from public.profiles
    where id = auth.uid() and role IN ('property_manager', 'admin', 'estate_manager')
  )
);

-- 5. Force specific Admin User Role
INSERT INTO public.profiles (id, full_name, role)
SELECT id, 'Justus Olawole', 'property_manager'
FROM auth.users
WHERE email = 'justusolawole@gmail.com'
ON CONFLICT (id) DO UPDATE
SET role = 'property_manager';
