-- 1. Fix Schema: Add missing 'house_id' column to 'profiles' table
ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS house_id UUID REFERENCES public.houses(id) ON DELETE SET NULL;

-- 2. Fix Admin User: Ensure profile exists and has 'property_manager' role
--    This finds the user by email in auth.users and updates/inserts their profile
INSERT INTO public.profiles (id, full_name, role)
SELECT id, 'Justus Olawole', 'property_manager'
FROM auth.users
WHERE email = 'justusolawole@gmail.com'
ON CONFLICT (id) DO UPDATE
SET role = 'property_manager';
