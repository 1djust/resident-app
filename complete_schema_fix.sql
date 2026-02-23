-- 1. Create Streets Table (if not exists)
CREATE TABLE IF NOT EXISTS streets (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_street_name_type UNIQUE (name, type)
);

-- 2. Create Houses Table (if not exists)
CREATE TABLE IF NOT EXISTS houses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    street_id UUID NOT NULL REFERENCES streets(id) ON DELETE CASCADE,
    house_number TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT unique_house_on_street UNIQUE (street_id, house_number)
);

-- 3. Add 'house_id' column to 'profiles' table (if not exists)
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS house_id UUID REFERENCES public.houses(id) ON DELETE SET NULL;

-- 4. Enable RLS on all tables
ALTER TABLE streets ENABLE ROW LEVEL SECURITY;
ALTER TABLE houses ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- 5. Drop ALL potentially conflicting policies
-- Streets
DROP POLICY IF EXISTS "Public can view active streets" ON streets;
DROP POLICY IF EXISTS "Admins can manage streets" ON streets;
-- Houses
DROP POLICY IF EXISTS "Public can view active houses" ON houses;
DROP POLICY IF EXISTS "Admins can manage houses" ON houses;
-- Profiles
DROP POLICY IF EXISTS "Users can insert their own profile" ON profiles;
DROP POLICY IF EXISTS "Users can view own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON profiles;
DROP POLICY IF EXISTS "Public profiles are viewable by everyone." ON profiles;
DROP POLICY IF EXISTS "Users can insert their own profile." ON profiles;
DROP POLICY IF EXISTS "Users can update own profile." ON profiles;

-- 6. Re-Create Policies
-- Streets Policies
CREATE POLICY "Public can view active streets" ON streets FOR SELECT
    USING (is_active = true OR auth.role() = 'authenticated');

CREATE POLICY "Admins can manage streets" ON streets FOR ALL
    USING (auth.uid() IN (SELECT id FROM profiles WHERE role IN ('property_manager', 'admin')));

-- Houses Policies
CREATE POLICY "Public can view active houses" ON houses FOR SELECT
    USING (is_active = true OR auth.role() = 'authenticated');

CREATE POLICY "Admins can manage houses" ON houses FOR ALL
    USING (auth.uid() IN (SELECT id FROM profiles WHERE role IN ('property_manager', 'admin')));

-- Profiles Policies
CREATE POLICY "Users can insert their own profile" ON profiles FOR INSERT
WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can view own profile" ON profiles FOR SELECT
USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE
USING (auth.uid() = id);

CREATE POLICY "Admins can view all profiles" ON profiles FOR SELECT
USING (
  exists (
    select 1 from public.profiles
    where id = auth.uid() and role IN ('property_manager', 'admin', 'estate_manager')
  )
);

-- 7. Ensure Admin User ('justusolawole@gmail.com') has correct role
INSERT INTO public.profiles (id, full_name, role)
SELECT id, 'Justus Olawole', 'property_manager'
FROM auth.users
WHERE email = 'justusolawole@gmail.com'
ON CONFLICT (id) DO UPDATE
SET role = 'property_manager';
